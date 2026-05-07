---
description: Create a shadcn-styled React component in apps/web with a demo route and a Vitest test.
allowed-tools: Read, Glob, Grep, Write, Edit, Bash(pnpm:*)
argument-hint: <ComponentName>
---

Create a new component named `$ARGUMENTS` (PascalCase) in
`apps/web/components/`.

Conventions to match (read an existing component first):

1. **Location**:
   - UI primitives → `apps/web/components/ui/<kebab-case>.tsx`
   - Domain components → `apps/web/components/<domain>/<KebabCase>.tsx`
   - If unsure, ask which.

2. **Implementation**:
   - `"use client"` only if the component uses hooks or browser APIs.
     Server components by default.
   - Props as a typed `type` alias (not interface) — `type ${ARGUMENTS}Props = { ... }`.
   - `forwardRef` if it wraps a native element that callers might
     ref into.
   - Tailwind utilities; use `cn()` helper from `lib/utils.ts` to
     merge className.
   - Variants via `class-variance-authority` if the component has more
     than two visual states.
   - No inline styles, no `style={{}}` — use Tailwind.
   - All interactive elements have accessible labels and keyboard support.

3. **Demo route** at `apps/web/app/_demo/${kebab-case}/page.tsx` showing
   each variant, each state (default, hover, disabled, loading,
   error). This is gated behind a dev-only check; use it for visual
   regression and your own sanity checking.

4. **Test** at `apps/web/components/<path>/<KebabCase>.test.tsx`
   using Vitest + Testing Library:
   - Renders with default props.
   - Forwards ref correctly (if applicable).
   - Calls `onClick`/`onChange` when interacted with.
   - Renders all visual variants without throwing.

5. After writing, run:
   ```
   pnpm --filter web vitest run components/<path>/<KebabCase>.test.tsx
   pnpm --filter web tsc --noEmit
   ```
   and report results.

Do not introduce new dependencies. If you think you need one
(`react-aria`, `framer-motion`, etc.), ask first.
