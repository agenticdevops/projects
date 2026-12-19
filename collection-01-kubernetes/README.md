# Collection 01: Kubernetes

Agents for the jobs a Kubernetes admin or platform engineer does. Every project in this collection runs on the same lab environment.

## Lab environment

From the repo root:

```
./collection-01-kubernetes/shared/up.sh
kubectl apply -f collection-01-kubernetes/shared/apps.yaml
```

- `shared/kind-config.yaml`: a 2-node kind cluster called `agentic`
- `shared/apps.yaml`: sample workloads in namespace `apps` (web, api, db, cache)
- `shared/down.sh`: deletes the cluster

## Projects

| Ep | Project | Framework | Folder |
|---|---|---|---|
| 1 | A Kubernetes agent that can look but can't touch | Claude Code | [ep01-readonly-agent](ep01-readonly-agent) |
| 2 | Teach your Kubernetes agent your team's runbook: Fable vs Haiku + a skill | Claude Code + Agent Skills | [ep02-troubleshooter](ep02-troubleshooter) |
| 2 | Troubleshooter with a runbook skill | Claude Code + Skills | coming soon |
| 3 | Observability copilot | Claude Agent SDK | coming soon |
| 4 | Helm and Kustomize author | Goose | coming soon |
| 5 | Rightsizing (requests, limits, HPA, VPA) | Claude Code in GitHub Actions | coming soon |
| 6 | Security and policy advisor | CrewAI | coming soon |
| 7 | Release agent (Argo CD, canary) | LangGraph | coming soon |
| 8 | Instrumentation (OpenTelemetry, Grafana) | to be decided | coming soon |
