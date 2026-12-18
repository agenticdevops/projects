#!/usr/bin/env bash
set -euo pipefail
kubectl set env deployment/api -n apps DB_HOST=db
kubectl rollout status deployment/api -n apps --timeout=120s
