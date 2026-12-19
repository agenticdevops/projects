#!/usr/bin/env bash
# Run one incident question N times with the runbook skill and N times without it.
# Usage: ./compare.sh <incident-id> "<question>" [N]
# Writes runs/<id>-skill-<n>.jsonl and runs/<id>-noskill-<n>.jsonl
# MODEL=haiku ./compare.sh ... runs another model and writes to runs/haiku/ instead.
set -euo pipefail
cd "$(dirname "$0")"
id=$1; q=$2; n=${3:-3}
out=runs${MODEL:+/$MODEL}
mkdir -p "$out"
for i in $(seq "$n"); do
  ./ask.sh "$q" > "$out/$id-skill-$i.jsonl"
done
mv .claude/skills /tmp/apps-triage-skills.$$
trap 'mv /tmp/apps-triage-skills.$$ .claude/skills' EXIT
for i in $(seq "$n"); do
  ./ask.sh "$q" > "$out/$id-noskill-$i.jsonl"
done
