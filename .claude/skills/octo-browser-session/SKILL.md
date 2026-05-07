---
name: octo-browser-session
description: Use when writing browser-automation flows that drive Octo Browser via Playwright. Triggers on edits that import OctoClient, call connect_over_cdp, use playwright in worker tasks, or when the user asks to "scrape", "automate the browser", "fill the form", "drive the page". Enforces use of OctoClient.start_profile, attaching Playwright via the connection's ws_endpoint, wrapping actions in try/finally, capturing screenshot and HAR on failure, and never leaving a profile open.
---

# Octo Browser + Playwright session conventions

When you write a flow that drives a real browser via Octo + Playwright:

## Required structure

```python
from __future__ import annotations

from pathlib import Path
from uuid import UUID

from playwright.async_api import async_playwright

from octosync_core import get_logger
from octosync_integrations.octo import OctoClient

log = get_logger(__name__)


async def run_browser_flow(
    *,
    octo_token: str,
    profile_uuid: str,
    run_id: UUID,
    artifact_dir: Path,
) -> None:
    artifact_dir.mkdir(parents=True, exist_ok=True)

    async with OctoClient(octo_token) as octo:
        conn = await octo.start_profile(profile_uuid)
        try:
            async with async_playwright() as pw:
                browser = await pw.chromium.connect_over_cdp(conn.ws_endpoint)
                context = browser.contexts[0] if browser.contexts else await browser.new_context()

                # Always start a HAR for forensic value on failures
                page = context.pages[0] if context.pages else await context.new_page()

                try:
                    await _do_work(page)

                    await page.screenshot(
                        path=str(artifact_dir / f"{run_id}.success.png"),
                        full_page=True,
                    )
                except Exception:
                    # Capture forensics BEFORE closing — page may be unusable after
                    try:
                        await page.screenshot(
                            path=str(artifact_dir / f"{run_id}.failure.png"),
                            full_page=True,
                        )
                    except Exception:
                        log.exception("screenshot_capture_failed")
                    raise
                finally:
                    await context.close()
        finally:
            try:
                await octo.stop_profile(conn.uuid)
            except Exception:
                log.exception("octo_stop_failed", profile_uuid=conn.uuid)


async def _do_work(page) -> None:
    await page.goto("https://example.com", wait_until="domcontentloaded")
    # ...
```

## Required elements

1. **Always allocate via `OctoClient.start_profile`.** Don't connect
   to an arbitrary CDP port; the profile must be managed by Octo so
   it gets the right proxy/fingerprint config and is properly
   released when stopped.

2. **Attach via `connect_over_cdp(conn.ws_endpoint)`.** The
   `OctoConnection` object returned by `start_profile` has the
   `ws_endpoint` URL. Use it directly. Do NOT launch a fresh
   Chromium; you must attach to the Octo-managed instance.

3. **Reuse the existing context and page.** Octo profiles boot with
   a context; using `new_context()` discards Octo's fingerprint and
   defeats the purpose. Use `browser.contexts[0]` (and
   `context.pages[0]` if present) before creating new ones.

4. **Wrap actions in try/finally; profile stop is non-negotiable.**
   The structure:
   ```
   start_profile → try { do_work } finally { stop_profile }
   ```
   Even if `do_work` raises, `stop_profile` must run. Wrap
   `stop_profile` in its own try/except so a cleanup failure doesn't
   mask the original error.

5. **Capture forensics on failure.** Always screenshot on exception
   before re-raising, even if the screenshot itself fails (catch and
   log). HAR recording is recommended for debugging — start it on
   the context with `record_har_path=...`.

6. **Sensible navigation waits.** Default to
   `wait_until="domcontentloaded"`, not `"load"`. `"load"` waits for
   every image and analytics ping and times out frequently. Use
   `expect(...).to_be_visible()` or `page.wait_for_selector(...)` for
   the specific element you actually need.

7. **Timeouts everywhere.** `page.goto(url, timeout=30_000)` —
   default Playwright timeout is 30s, fine for most cases, but be
   explicit. For interactive elements, prefer `Locator.wait_for()`
   over arbitrary `asyncio.sleep`.

8. **Storage of artifacts.** Save to `artifact_dir / f"{run_id}.<kind>.png"`.
   The storage adapter handles uploading to S3 in prod. Don't write
   anywhere else.

## Anti-patterns

- ❌ `chromium.launch()` — bypasses Octo entirely
- ❌ `chromium.connect_over_cdp(some_port)` — only Octo's `ws_endpoint`
- ❌ Starting a profile without a try/finally to stop it
- ❌ `await page.wait_for_timeout(5000)` — flaky; use a real wait condition
- ❌ Catching the screenshot failure and silently dropping the original
  exception — re-raise the original
- ❌ Logging the page content / HTML — may contain PII
- ❌ Blocking the asyncio loop with sync calls (e.g., `time.sleep`)
