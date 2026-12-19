#!/usr/bin/env bash
# Put the apps back to the shared baseline and wait until everything is ready.
set -euo pipefail
cd "$(dirname "$0")/../.."
kubectl apply -f shared/apps.yaml >/dev/null
for d in db cache api web; do kubectl rollout status deployment/$d -n apps --timeout=180s; done
