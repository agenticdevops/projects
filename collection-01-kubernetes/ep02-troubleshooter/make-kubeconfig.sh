#!/usr/bin/env bash
# Write agent.kubeconfig: a kubeconfig that holds ONLY the read-only agent identity.
set -euo pipefail
cd "$(dirname "$0")"
CTX="${1:-kind-agentic}"
SERVER=$(kubectl config view --raw --minify --context "$CTX" -o jsonpath='{.clusters[0].cluster.server}')
CA=$(kubectl config view --raw --minify --context "$CTX" -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')
TOKEN=$(kubectl --context "$CTX" create token k8s-readonly-agent -n agents --duration=8h)
cat > agent.kubeconfig <<KC
apiVersion: v1
kind: Config
clusters:
- name: agentic
  cluster: {server: "$SERVER", certificate-authority-data: "$CA"}
users:
- name: k8s-readonly-agent
  user: {token: "$TOKEN"}
contexts:
- name: readonly-agent
  context: {cluster: agentic, user: k8s-readonly-agent}
current-context: readonly-agent
KC
chmod 600 agent.kubeconfig
echo "wrote agent.kubeconfig (token valid 8h)"
