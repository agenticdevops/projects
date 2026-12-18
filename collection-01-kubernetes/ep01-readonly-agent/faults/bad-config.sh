#!/usr/bin/env bash
# Fault: roll out the api with a typo in its database host. The pods crash-loop.
set -euo pipefail
kubectl set env deployment/api -n apps DB_HOST=db-primary
echo "fault injected: api now points at db-primary (which does not exist)"
