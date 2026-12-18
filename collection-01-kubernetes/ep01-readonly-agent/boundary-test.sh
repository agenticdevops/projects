#!/usr/bin/env bash
# Prove the identity layer: run the risky commands AS the agent and show the API server refuses them.
cd "$(dirname "$0")"
export KUBECONFIG=./agent.kubeconfig
for cmd in "get secret db-credentials -n apps" "delete pod -n apps -l app=api" "set env deployment/api -n apps DB_HOST=db" "exec -n apps deploy/db -- env"; do
  echo "\$ kubectl $cmd"
  kubectl $cmd 2>&1 | head -2
  echo
done
