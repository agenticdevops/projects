# Known issues in apps (team notes)

| Signature | What it means | Fix |
|---|---|---|
| api log `bad address 'db-primary'` | `db-primary` is the database name from the old cluster. It keeps coming back from an old values file. The database Service here is `db`. | Set `DB_HOST: db` in `deploy/apps/api.yaml`; ask payments-api to delete the old values file. |
| api Service has no endpoints while api pods are Running and ready | The Service selector drifted from `app: api` (the chart v2 rename to `api-v2` was never finished). | Set `spec.selector.app: api` on the Service in `deploy/apps/api.yaml`. |
| cache `OOMKilled`, exit code 137, during "warming" | The start-up warm-up loads more keys than the memory limit allows. Warm-up must stay under 50k keys, or the limit must be raised with platform's approval. | Lower the warm-up in `deploy/apps/cache.yaml`, or raise `limits.memory` to 256Mi with platform sign-off. |
| db `Pending` | The node has no room for the db's memory request. | Platform-data on-call. |
