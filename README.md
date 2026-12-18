# Agentic DevOps Projects

Hands-on projects where we build AI agents for real DevOps work, safely. Each project ships the agent, its safety profile and a step-by-step lab, and has a video in the Agentic DevOps Projects series on the School of DevOps YouTube channel.

## Collections

A collection is one domain. Each project in it builds one agent for one job a person in that domain does.

| Collection | Domain | Projects |
|---|---|---|
| [collection-01-kubernetes](collection-01-kubernetes) | Kubernetes platform engineering | 1 of 8 |

## How the repo is organised

```
collection-NN-<domain>/
  README.md            the collection's projects and lab environment
  shared/              the lab environment every project in the collection uses
  epNN-<project>/      one project: agent files, safety profile, README lab
templates/project/     the starting point for a new project
```

## Every project ships a safety profile

- **Identity:** least privilege, shipped as files (for example a Kubernetes `view` role).
- **Tools:** an allow list and deny rules for the agent, and a guard hook where it helps.
- **Keep in mind:** what can still go wrong, and what data leaves your machine.
- **Boundary test:** a script you run to prove the limits hold.

## Send us your use case

Want an agent for a job you do every week? [Open a project idea](../../issues/new?template=project-idea.yml). The best ones become episodes.

To add a project yourself, see [CONTRIBUTING.md](CONTRIBUTING.md).
