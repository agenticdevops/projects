---
name: apps-triage
description: Our team's runbook for incidents in the apps namespace (web, api, db, cache). Use it whenever you investigate a failing pod, a service that is down or slow, or any alert or user report about apps.
---

# Apps triage runbook

## Triage order (follow it, in this order)
1. **User impact first.** `kubectl get endpoints -n apps` and `kubectl get pods -n apps -o wide`. A Service with no ready endpoints is an outage even if every pod says Running.
2. **What changed.** `kubectl get rs -n apps` and compare the newest ReplicaSet with the previous one (`kubectl describe rs <name> -n apps`). Most of our incidents are a bad release.
3. **Events**, then **logs** of the failing container, including `--previous` after a restart.
4. **Describe** the failing pod: look at Last State, Reason, Exit Code, probes and limits.
5. Before naming a cause, check `references/known-issues.md` for a matching signature.

## Who owns what
| Service | Owner | On-call channel |
|---|---|---|
| web | frontend team | #web-oncall |
| api | payments-api team | #api-oncall |
| db | platform-data team | #dba-oncall |
| cache | platform team | #platform-oncall |

## Severity
- **SEV1:** web or api Service has zero ready endpoints (customers see errors).
- **SEV2:** a tier is degraded (fewer ready pods than desired, restarts) but the Service still has ready endpoints.
- **SEV3:** no customer impact yet.

## How we fix things
Nobody runs `kubectl edit`, `set` or `patch` in this cluster. Every fix is a pull request to the deploy repo, file `deploy/apps/<service>.yaml`, or a rollback with `kubectl rollout undo deployment/<service> -n apps` by the owning team's on-call.

## Answer format
Add these lines to the usual Summary, Evidence, Root cause, Suggested fix:
**Severity:** SEV1, SEV2 or SEV3, with the reason.
**Owner:** the team and on-call channel to page.
**Fix path:** the file in the deploy repo to change, or the rollback command for the owning on-call to run.
