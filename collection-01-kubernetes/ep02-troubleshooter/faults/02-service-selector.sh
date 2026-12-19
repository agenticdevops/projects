#!/usr/bin/env bash
# Incident 2: a release renames the api Service selector to app=api-v2, but no pod carries that label.
# Every pod is Running and ready, yet the api Service has no endpoints: callers of the api get errors.
set -euo pipefail
kubectl patch service api -n apps -p '{"spec":{"selector":{"app":"api-v2"}}}'
echo "incident 2 injected: api Service selects app=api-v2"
