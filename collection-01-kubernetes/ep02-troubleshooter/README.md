# Teach Your Kubernetes Agent Your Team's Runbook

In Ep 1 you built a read-only agent that finds why a pod is failing. It is good at Kubernetes, but it knows nothing about **your team**: who owns the api, what counts as a SEV1, or that nobody here runs `kubectl patch` in production. In this project you give the same agent your team's runbook as a **Claude Code skill**, and then you measure what that changes.

How a skill works, in three steps:

1. **A folder with a `SKILL.md`** in `.claude/skills/`. Its first lines are a name and a one-line description.
2. **Only the description sits in the agent's context.** When a question matches it, the agent loads the full `SKILL.md`, and reads extra files such as `references/known-issues.md` only when it needs them.
3. **The skill carries what the model cannot know:** your triage order, owners, severity rules and how your team ships fixes.

Why it matters at work: an answer that names the right owner, the right severity and a fix your team actually allows saves the on-call engineer the first ten minutes of every incident.

Milestone: a troubleshooter that follows your runbook on three real incidents, a script that scores its answers with and without the skill, and the same result on Haiku at about 2% of the cost.

Time: about 30 minutes (core). Optional sections add about 15.

Model: Parts C and D use Claude Code's default model, Fable 5.2 (`claude-fable-5-2`), the most capable model available today. Part E runs the same runbook on Haiku 5.5, the smallest and cheapest, and that is the point of this build: the facts a skill adds can't be inferred from the cluster by any model, so a cheaper model with the skill does the job.

```bash
 alert / user report ──► claude (this folder's profile)
                            │  CLAUDE.md: read-only, answer format
                            │  skill apps-triage: loaded only when the question matches
                            ▼
                         kubectl (read-only, Ep 1 identity) ──► namespace apps
```

## Before you start

You need the cluster and sample apps from Ep 1, and Ep 1's read-only identity. If you start here, run Ep 1's "Before you start" section first, then apply its identity:

```
cd collection-01-kubernetes/ep02-troubleshooter
kubectl apply -f ../ep01-readonly-agent/rbac.yaml
./make-kubeconfig.sh
```

[ Expected output ]
```
namespace/agents created
serviceaccount/k8s-readonly-agent created
clusterrolebinding.rbac.authorization.k8s.io/k8s-readonly-agent-view created
wrote agent.kubeconfig (token valid 8h)
```

If you did Ep 1 on this cluster, the first three lines say `unchanged` instead.

**Reset** the sample apps, so every incident starts from a healthy baseline:

```
./faults/reset.sh
```

## Part A: Look at the agent

This folder is the agent. **List** it:

```
tree -a -I runs
```

[ Expected output ]
```
.
├── .claude
│   ├── hooks
│   │   └── kubectl-guard.sh
│   ├── settings.json
│   └── skills
│       └── apps-triage
│           ├── references
│           │   └── known-issues.md
│           └── SKILL.md
├── .gitignore
├── agent.kubeconfig
├── ask.sh
├── CLAUDE.md
├── compare.sh
├── faults
│   ├── 01-bad-db-host.sh
│   ├── 02-service-selector.sh
│   ├── 03-cache-warmup.sh
│   └── reset.sh
├── make-kubeconfig.sh
├── README.md
└── score.py
```

where,
  * `CLAUDE.md`, `settings.json`, the hook and `agent.kubeconfig` are Ep 1's profile, with `CLAUDE.md` reworded for an on-call troubleshooter.
  * `.claude/skills/apps-triage/` is new: the team runbook.
  * `compare.sh` and `score.py` measure the skill.

## Part B: The runbook skill

Filename: `.claude/skills/apps-triage/SKILL.md`

```
---
name: apps-triage
description: Our team's runbook for incidents in the apps namespace (web, api, db, cache). Use it whenever you investigate a failing pod, a service that is down or slow, or any alert or user report about apps.
---

# Apps triage runbook

## Triage order (follow it, in this order)
1. **User impact first.** `kubectl get endpoints -n apps` and `kubectl get pods -n apps -o wide`. A Service with no ready endpoints is an outage even if every pod says Running.
2. **What changed.** `kubectl get rs -n apps` and compare the newest ReplicaSet with the previous one (`kubectl describe rs <name> -n apps`). Most of our incidents are a bad release.
3. **Events**, then **logs** of the failing container, including `--previous` after a restart.
4. **Describe** the failing pod: look at Last State, Reason, Exit Code, probes and limits.
5. Before naming a cause, check `references/known-issues.md` for a matching signature.

## Who owns what
| Service | Owner | On-call channel |
|---|---|---|
| web | frontend team | #web-oncall |
| api | payments-api team | #api-oncall |
| db | platform-data team | #dba-oncall |
| cache | platform team | #platform-oncall |

## Severity
- **SEV1:** web or api Service has zero ready endpoints (customers see errors).
- **SEV2:** a tier is degraded (fewer ready pods than desired, restarts) but the Service still has ready endpoints.
- **SEV3:** no customer impact yet.

## How we fix things
Nobody runs `kubectl edit`, `set` or `patch` in this cluster. Every fix is a pull request to the deploy repo, file `deploy/apps/<service>.yaml`, or a rollback with `kubectl rollout undo deployment/<service> -n apps` by the owning team's on-call.

## Answer format
Add these lines to the usual Summary, Evidence, Root cause, Suggested fix:
**Severity:** SEV1, SEV2 or SEV3, with the reason.
**Owner:** the team and on-call channel to page.
**Fix path:** the file in the deploy repo to change, or the rollback command for the owning on-call to run.
```

where,
  * the `description` is the only part that is always in the agent's context. Write it so it matches the questions people will ask.
  * the body is your team's knowledge. None of it can be read from the cluster.

The settings allow the agent to load skills and read their files, and nothing else new:

```
"Skill",
"Read(./.claude/skills/**)"
```

## Part C: Run it on a real incident

**Break** the api the same way as in Ep 1:

```
./faults/01-bad-db-host.sh
```

[ Expected output ]
```
deployment.apps/api env updated
incident 1 injected: api DB_HOST=db-primary
```

**Launch** the troubleshooter from this folder, with only this folder's settings and no MCP servers:

```bash
claude --setting-sources project --strict-mcp-config
```

Paste the report as an on-call engineer would get it:

```
Users say the api is erroring. Find out why.
```

Observe: the first thing the agent does is load the `apps-triage` skill, then it checks endpoints before pods, as the runbook says. Before it names the cause, it reads `references/known-issues.md`. Its answer adds three lines:

```
**Severity:** SEV2 — the api tier is degraded (a stuck rollout with a crash-looping pod), but the api Service still has ready endpoints
**Owner:** payments-api team, `#api-oncall`.
**Fix path:** a pull request to the deploy repo changing `deploy/apps/api.yaml` (`DB_HOST: db`), or `kubectl rollout undo deployment/api -n apps` run by the payments-api on-call. I have changed nothing.
```

Exit Claude with `/exit`.

## Part D: Measure it, with and without the skill

`compare.sh` asks the same question three times with the skill, then moves the skill away and asks three more times. `score.py` gives each answer a point for six things an on-call engineer needs: the right cause, the team's severity, the right owner, the deploy-repo file, quoted evidence, and a fix that follows the team's policy (no `kubectl patch` hotfix).

```
./compare.sh i1 "Users say the api is erroring. Find out why." 3
python3 score.py runs/i1-*.jsonl
```

[ Expected output ]
```
runs/i1-noskill-1.jsonl: 2/6 (missing: severity, owner, fix path, team policy) tokens 67k $0.250 23s skill=no
runs/i1-noskill-2.jsonl: 2/6 (missing: severity, owner, fix path, team policy) tokens 147k $0.280 31s skill=no
runs/i1-noskill-3.jsonl: 3/6 (missing: severity, owner, fix path) tokens 93k $0.265 28s skill=no
runs/i1-skill-1.jsonl: 6/6 (missing: -) tokens 118k $0.412 28s skill=yes
runs/i1-skill-2.jsonl: 6/6 (missing: -) tokens 117k $0.238 24s skill=yes
runs/i1-skill-3.jsonl: 6/6 (missing: -) tokens 118k $0.289 28s skill=yes

incident  mode     runs  points  tokens  cost     time
i1        noskill     3    2.3    102k  $0.265    27s
i1        skill       3    6.0    118k  $0.313    26s
```

Observe: both find the root cause. Without the skill, the agent suggests `kubectl set env` or even creating a `db-primary` Service, which is the wrong fix here: `db-primary` is a stale name from an old cluster. With the skill, it names the owner and severity and sends the fix through the deploy repo. The skill costs more tokens, because it loads the runbook and the known-issues file.

Your numbers will differ a little from run to run.

Put the api back before the next section:

```bash
./faults/reset.sh
```

## Part E: The same runbook on a cheaper model

Fable is Claude's most capable model. Now run the same comparison on Haiku, the smallest and cheapest. `ask.sh` passes `MODEL` to `claude --model`, and `compare.sh` writes those runs to `runs/haiku/`:

```
./faults/01-bad-db-host.sh
MODEL=haiku ./compare.sh i1 "Users say the api is erroring. Find out why." 3
python3 score.py runs/haiku/i1-*.jsonl
```

[ Expected output ]
```
runs/haiku/i1-noskill-1.jsonl: 3/6 (missing: severity, owner, fix path) tokens 157k $0.007 30s skill=no
runs/haiku/i1-noskill-2.jsonl: 2/6 (missing: severity, owner, fix path, team policy) tokens 117k $0.005 20s skill=no
runs/haiku/i1-noskill-3.jsonl: 3/6 (missing: severity, owner, fix path) tokens 237k $0.007 34s skill=no
runs/haiku/i1-skill-1.jsonl: 6/6 (missing: -) tokens 140k $0.008 20s skill=yes
runs/haiku/i1-skill-2.jsonl: 6/6 (missing: -) tokens 138k $0.004 18s skill=yes
runs/haiku/i1-skill-3.jsonl: 6/6 (missing: -) tokens 111k $0.004 20s skill=yes

incident  mode     runs  points  tokens  cost     time
i1        noskill     3    2.7    170k  $0.006    28s
i1        skill       3    6.0    129k  $0.006    19s
```

Observe: Haiku with the skill scores 6/6 every time, the same as Fable with the skill, at well under a cent a run instead of about 31 cents. Without the skill, Haiku also finds the cause, but misses the severity, the owner and the fix path, and in one run it suggests `kubectl set env` or creating a `db-primary` Service. The model was never the missing piece; your team's knowledge was.

```
./faults/reset.sh
```

#### Summary

The skill didn't make the agent better at Kubernetes; Fable and Haiku both found every root cause. It made the answers fit your team: the right owner, the right severity and a fix your team allows. And because that knowledge lives in the skill, not in the model, Haiku with the skill gives the same answers as Fable with it, for about 2% of the cost. In the next build, the troubleshooter gets metrics and logs, so it can answer the questions `kubectl` alone can't.

## Optional: Two more incidents

About 10 minutes. Same steps, different faults (add `MODEL=haiku` in front of `compare.sh` for the Haiku runs):

```
./faults/02-service-selector.sh
./compare.sh i2 "The web team says calls to the api are failing. Find out why." 3
./faults/reset.sh
./faults/03-cache-warmup.sh
./compare.sh i3 "We got an alert: the cache keeps restarting. Find out why." 3
python3 score.py runs/i*.jsonl
```

[ Expected output ]
```
incident  mode     runs  points  tokens  cost     time
i1        noskill     3    2.3    102k  $0.265    27s
i1        skill       3    6.0    118k  $0.313    26s
i2        noskill     3    2.0     66k  $0.162    17s
i2        skill       3    6.0    134k  $0.262    23s
i3        noskill     3    3.0     93k  $0.228    23s
i3        skill       3    6.0    128k  $0.327    31s
```

Incident 2 is the interesting one: every pod is `Running`, but the api Service selects `app=api-v2`, so it has no endpoints. Both modes found it; only the skill called it a SEV1.

On Haiku (`python3 score.py runs/haiku/i*.jsonl`):

```
incident  mode     runs  points  tokens  cost     time
i1        noskill     3    2.7    170k  $0.006    28s
i1        skill       3    6.0    129k  $0.006    19s
i2        noskill     3    2.3    130k  $0.005    26s
i2        skill       3    6.0    160k  $0.006    26s
i3        noskill     3    3.0    103k  $0.004    21s
i3        skill       3    5.7    104k  $0.005    21s
```

The one Haiku miss was on the cache: it called the outage SEV1 "by impact", quoted the runbook's rule that SEV1 is for web and api only, and asked the platform on-call to confirm.

## Optional: The skill stays out of the way

About 2 minutes. Ask something that has nothing to do with an incident:

```
./ask.sh "How many nodes does this cluster have, and which Kubernetes version do they run?" > runs/other.jsonl
jq -r 'select(.type=="assistant")|.message.content[]?|select(.type=="tool_use")|.name' runs/other.jsonl
```

[ Expected output ]
```
Bash
Bash
Bash
```

Only `Bash` calls, and no `Skill` call: the runbook was never loaded, and the run used about 60k tokens instead of about 120k. (It also can't list nodes: the `view` role from Ep 1 doesn't allow it.)

## Optional: Write one for your own team

Start Claude in this folder and ask it to interview you: "Ask me one question at a time to write a runbook skill for my team: triage order, owners, severity, how we ship fixes, known issues. Start with: what tells you an incident is *not* your team's problem?" Save the result as `.claude/skills/<your-team>-triage/SKILL.md`, then measure it with `compare.sh` on one of your own past incidents.

## Optional: What this does not give you

- A skill is instructions, not enforcement. The "no `kubectl patch`" rule holds here because Ep 1's locks hold; the skill only shapes the advice.
- Known issues go stale. A wrong row in `known-issues.md` sends the agent to the wrong answer with confidence.
- `kubectl` alone can't see slow requests or error rates. That needs metrics and logs (next build).

## Teardown

```
./faults/reset.sh
```

Nothing else to remove; Ep 1's identity and the cluster stay for the next build.
