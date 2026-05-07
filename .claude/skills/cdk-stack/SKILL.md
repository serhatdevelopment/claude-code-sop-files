---
name: cdk-stack
description: Use when editing AWS CDK stacks under infra/cdk/. Triggers on edits to infra/cdk/stacks/*.py, infra/cdk/app.py, or when the user asks to "add an AWS resource", "expose this on a load balancer", "store this in S3", or similar. Enforces no public RDS, encryption at rest on storage, least-privilege IAM, secrets via Secrets Manager (never env vars in task defs), tags on every construct, explicit removal_policy, and explicit log retention.
---

# CDK stack conventions

## Resource hygiene

Apply ALL of these to every new construct you create:

```python
from aws_cdk import RemovalPolicy, Tags
from aws_cdk import aws_logs as logs
from aws_cdk import aws_s3 as s3

bucket = s3.Bucket(
    self,
    "Artifacts",
    encryption=s3.BucketEncryption.S3_MANAGED,
    block_public_access=s3.BlockPublicAccess.BLOCK_ALL,
    enforce_ssl=True,
    versioned=True,
    removal_policy=RemovalPolicy.DESTROY if not self.is_prod else RemovalPolicy.RETAIN,
    auto_delete_objects=not self.is_prod,
    lifecycle_rules=[
        s3.LifecycleRule(
            transitions=[
                s3.Transition(
                    storage_class=s3.StorageClass.INFREQUENT_ACCESS,
                    transition_after=Duration.days(30),
                )
            ],
            expiration=Duration.days(365),
        )
    ],
)

Tags.of(bucket).add("Project", "octosync")
Tags.of(bucket).add("Env", self.env_name)
Tags.of(bucket).add("Owner", "platform")
```

## Hard rules

### Storage
- S3: `BlockPublicAccess.BLOCK_ALL` always; encryption set explicitly
  (`S3_MANAGED` minimum, `KMS` for sensitive); `enforce_ssl=True`;
  lifecycle rules to transition/expire.
- DynamoDB: `point_in_time_recovery=True` in prod; encryption set
  explicitly.
- EBS volumes: encrypted via the AMI default — verify in synth output.

### Database
- RDS: `publicly_accessible=False` always; `multi_az=True` in prod;
  `backup_retention=Duration.days(7)` minimum in prod;
  `storage_encrypted=True`; `deletion_protection=True` in prod.
- Database creds: `Credentials.from_generated_secret(...)` so the
  password lands in Secrets Manager. Never hardcode.

### Networking
- No security group with `Peer.any_ipv4()` ingress, **except** the
  ALB stack on ports 80/443.
- All other security groups: ingress only from another security
  group ID, on the specific port needed.
- VPCs: split public/private subnets explicitly. Private subnets get
  NAT for egress; public for ingress only.

### Secrets
- Secrets Manager, never env vars in the task definition. Pass via
  `secrets={"FOO_TOKEN": ecs.Secret.from_secrets_manager(secret)}`.
- IAM grants: only the specific secret ARN. Never `secretsmanager:*`
  with a wildcard resource.

### IAM
- One role per service. No "shared" roles.
- Inline policies preferred over managed policies for service-specific
  permissions (easier to review).
- Wildcards (`s3:*`, `*` resource) need a one-line comment justifying
  why narrowing isn't possible.

### Logging
- Every Lambda, ECS task definition, RDS instance, ALB → CloudWatch
  log group with explicit `retention=logs.RetentionDays.X`. Default
  to `ONE_MONTH` for non-prod, `ONE_YEAR` for prod.
- Log groups must have `removal_policy=RemovalPolicy.DESTROY` in
  non-prod (so cleanup doesn't fail).

### Tags
Every construct gets:
- `Project=octosync`
- `Env=<dev|staging|prod>`
- `Owner=platform`

Apply at the stack level when possible:
```python
Tags.of(self).add("Project", "octosync")
```
This propagates to all child constructs.

### Removal policy
**Always explicit, never default.**
- Stateless resources (Lambda, ALB, ECS service): `DESTROY`
- Stateful resources (RDS, S3, DynamoDB):
  - dev/staging: `DESTROY` (with `auto_delete_objects=True` for S3)
  - prod: `RETAIN`
- Use a context flag to switch:
  ```python
  is_prod = self.node.try_get_context("environment") == "prod"
  ```

## Cross-stack references

Pass resources between stacks via constructor args, not via
`from_*_arn(...)` lookups:

```python
# In app.py
network = NetworkStack(app, "NetworkStack-Dev", ...)
db = DatabaseStack(app, "DatabaseStack-Dev", vpc=network.vpc, ...)
compute = ComputeStack(
    app, "ComputeStack-Dev",
    vpc=network.vpc,
    db_secret=db.secret,
    db_security_group=db.security_group,
)
```

This makes synth-time validation work and avoids drift issues.

## Tests

Every new stack gets a test under `infra/cdk/tests/`:

```python
from aws_cdk import App, assertions

from infra.cdk.stacks.compute import ComputeStack


def test_compute_stack_has_no_public_ingress() -> None:
    app = App(context={"environment": "dev"})
    stack = ComputeStack(app, "Test", ...)
    template = assertions.Template.from_stack(stack)

    sgs = template.find_resources("AWS::EC2::SecurityGroup")
    for sg_id, sg in sgs.items():
        if "ALB" in sg_id:
            continue  # ALB is the one exception
        for rule in sg.get("Properties", {}).get("SecurityGroupIngress", []):
            assert rule.get("CidrIp") != "0.0.0.0/0", f"{sg_id} has public ingress"
```

Required test invariants:
- No public ingress (except ALB)
- All RDS instances have `PubliclyAccessible: false`
- All S3 buckets have `BlockPublicAccess` set
- All log groups have `RetentionInDays` set
- All resources have the standard tags

## Anti-patterns

- ❌ `Bucket(self, "X")` with no encryption / public access settings
- ❌ Env vars in `ContainerDefinition.environment={"FOO_TOKEN": secret_value}`
  — use `secrets=` instead
- ❌ `Role.from_role_arn(...)` with a hardcoded ARN — IDs change per env
- ❌ `RemovalPolicy.SNAPSHOT` on dev resources — produces orphaned
  snapshots
- ❌ Cross-account references via ARN strings — use account context
  variables
- ❌ Security groups defined inline on each service — define them
  centrally and pass them down
