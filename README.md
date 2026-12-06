# oci-dns-traffic-steering

Global traffic steering on **OCI DNS**: a primary zone, an **HTTP health-check
monitor** probing two endpoints, and a **FAILOVER steering policy** that serves
the primary answer until health checks drop it, then falls over to the
secondary. A Monitoring CRITICAL alarm fires when endpoints report unhealthy.
Plus a dependency-free Python auditor that checks a steering policy
configuration JSON against failover guardrails.

## Deployment status (read this first)

Nothing in this repo has been applied to a live OCI tenancy. What has actually
run, in CI and locally:

- 23 Python unit + hygiene tests (`python -m unittest discover -s tests`)
- `terraform fmt -check -recursive`, `init -backend=false`, `validate`
- 6 offline `terraform test` runs against a mocked provider (no cloud calls)

The Python auditor runs offline against JSON documents. The bundled
`audit/sample_steering_policy.json` is a SIMULATED, hand-written sample,
clearly labeled as such. Real deployment waits on tenancy credentials and
explicit approval; see the bottom of this README.

## Architecture

```
Health Checks monitor (HTTPS /healthz every 30s)
        |  results feed
        v
DNS steering policy (FAILOVER, TTL 30s)
        |  primary A answer, secondary on failure
        v
PRIMARY DNS zone (app.example.com)
        |
Monitoring alarm (isHealthy < 1) -> ONS topic -> email
```

| Module | Resources |
|---|---|
| `health` | HTTP health-check monitor (HTTPS, 30 s interval, GET /healthz) |
| `dns` | PRIMARY zone, FAILOVER steering policy, policy attachment |
| `monitoring` | ONS topic + email subscription + CRITICAL alarm on isHealthy |

## Python tool: steering policy auditor

`audit/steering_policy_auditor.py` validates a steering policy document:
FAILOVER template, at least two answers with unique names and valid rtypes,
contiguous priorities starting at 1, TTL of 300 s or less, and an attached
health-check monitor. Pure standard library, no OCI SDK.

```sh
python audit/steering_policy_auditor.py < audit/sample_steering_policy.json
```

## CI

GitHub Actions (`.github/workflows/ci.yml`) runs the Python test matrix
(3.10-3.12) and the Terraform gates above. Everything runs with no cloud
credentials.

## Real deployment path (not done yet)

1. Fill `terraform/environments/dev/terraform.tfvars` from `.example` (never commit it).
2. `terraform -chdir=terraform/environments/dev init && apply` with your own tenancy.
3. Verify the zone's nameservers at your registrar so the zone resolves.
4. Only after a verified `apply` may anyone claim this is deployed. No Oracle
   confidential code or customer data is used anywhere in this repo.
