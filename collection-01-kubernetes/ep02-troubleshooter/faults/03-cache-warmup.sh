#!/usr/bin/env bash
# Incident 3: the cache now warms 400k keys on start-up, under a 32Mi memory limit. It is OOMKilled and restarts.
set -euo pipefail
kubectl patch deployment cache -n apps --type=strategic -p '{"spec":{"template":{"spec":{"containers":[{"name":"redis",
  "command":["sh","-c"],
  "args":["redis-server --enable-debug-command yes & sleep 2; echo cache: warming 400000 keys; redis-cli DEBUG POPULATE 400000 warm 64; echo cache: warm; wait"],
  "resources":{"requests":{"memory":"32Mi"},"limits":{"memory":"32Mi"}}}]}}}}'
echo "incident 3 injected: cache warm-up of 400k keys under a 32Mi limit"
