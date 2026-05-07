---
description: Scaffold a new AWS CDK stack class under infra/cdk/stacks/ and wire it into app.py.
allowed-tools: Read, Glob, Grep, Write, Edit, Bash(cdk synth:*), Bash(cdk ls:*)
argument-hint: <StackName>
---

Create a new CDK stack named `$ARGUMENTS` at
`infra/cdk/stacks/${stack_name}.py` (snake_case file, PascalCase class).

Reference existing stacks (`network.py`, `database.py`, `compute.py`)
for conventions:

1. **Stack class** subclassing `aws_cdk.Stack`:
   - Constructor takes `scope`, `construct_id`, plus typed kwargs for
     anything from another stack (VPC, security group, secret, etc.).
   - Use `RemovalPolicy.DESTROY` for dev contexts, `.RETAIN` for prod.
     Decide based on `self.node.try_get_context("environment")`.
   - Tag every construct with `Project=octosync`, `Env=<env>`,
     `Owner=platform`.
   - Resources expose what other stacks need as instance attributes
     (e.g., `self.bucket`, `self.endpoint`).

2. **Wire into `infra/cdk/app.py`** with the same dev/prod context
   pattern. Cross-stack references via constructor args, not via
   `from_stack` lookups (cleaner).

3. **Tests** at `infra/cdk/tests/test_${stack_name}.py`:
   - Synthesize the stack and assert on the resulting template:
     - No security group with `0.0.0.0/0` ingress (except the ALB stack).
     - All S3 buckets have `BlockPublicAccess.BLOCK_ALL`.
     - All KMS keys have rotation enabled.
     - All RDS instances have `PubliclyAccessible=false`.
     - All log groups have `RetentionInDays` set.
   - Use `assertions.Template.from_stack(stack)` and
     `template.has_resource_properties(...)`.

4. After writing, run:
   ```
   cd infra/cdk && cdk synth $ARGUMENTS-Dev
   ```
   and confirm it synths cleanly. Do NOT run `cdk deploy` — that's
   denied in this project.

5. Report any synth errors and what you changed. Do not assume; read
   the existing stacks if uncertain about a CDK construct.
