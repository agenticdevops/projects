#!/usr/bin/env bash
# Incident 1: a release points the api at a database host that does not exist. The api crash-loops.
set -euo pipefail
kubectl set env deployment/api -n apps DB_HOST=db-primary
echo "incident 1 injected: api DB_HOST=db-primary"
