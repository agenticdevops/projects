#!/usr/bin/env bash
# Create the 2-node kind cluster "agentic" used by every project in this collection.
set -euo pipefail
cd "$(dirname "$0")"
kind get clusters | grep -qx agentic || kind create cluster --config kind-config.yaml
kubectl cluster-info --context kind-agentic
