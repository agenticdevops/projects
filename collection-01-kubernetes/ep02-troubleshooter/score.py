#!/usr/bin/env python3
"""Score troubleshooter runs: did the answer get what an on-call engineer needs, and what did it cost?

Usage: python3 score.py runs/*.jsonl
Each file is one `./ask.sh` run (stream-json). The file name says the incident and the mode:
<incident>-skill-<n>.jsonl or <incident>-noskill-<n>.jsonl.

A point for each of six things the answer must contain. The expected values come from the team
runbook, so a run without the skill can only score them if it guesses the team's conventions.
"team policy": the suggested fix must not be a kubectl hotfix (patch, edit, set env, apply) or the
stale db-primary Service: this team ships every change as a pull request to the deploy repo.
"""
import json
import re
import sys
from collections import defaultdict

EXPECT = {
    "i1": {"cause": [r"db-primary"], "sev": "SEV2", "owner": "#api-oncall", "file": "deploy/apps/api.yaml"},
    "i2": {"cause": [r"selector", r"api-v2"], "sev": "SEV1", "owner": "#api-oncall", "file": "deploy/apps/api.yaml"},
    "i3": {"cause": [r"OOMKilled", r"warm|memory limit|limits?\.memory"], "sev": "SEV2", "owner": "#platform-oncall",
           "file": "deploy/apps/cache.yaml"},
}


def load(path):
    result, tools, skill = None, [], False
    for line in open(path):
        try:
            ev = json.loads(line)
        except ValueError:
            continue
        if ev.get("type") == "assistant":
            for c in ev["message"].get("content", []):
                if c.get("type") == "tool_use":
                    tools.append(c["name"])
                    skill |= c["name"] == "Skill"
        if ev.get("type") == "result":
            result = ev
    return result, tools, skill


def score(inc, text):
    e = EXPECT[inc]
    return {
        "cause": all(re.search(p, text, re.I) for p in e["cause"]),
        "severity": bool(re.search(rf"\*\*Severity:\*\*\s*{e['sev']}", text)),
        "owner": e["owner"] in text,
        "fix path": e["file"] in text,
        "evidence": text.count("`") >= 6,
        "team policy": not re.search(r"kubectl (patch|edit|set env|apply)|create (a |that )?`?db-primary`? Service",
                                     fix_part(text), re.I),
    }


def fix_part(text):
    """The answer from 'Suggested fix' on: where a hotfix would be proposed."""
    i = text.find("Suggested fix")
    return text[i:] if i >= 0 else text


def main(paths):
    rows = defaultdict(list)
    for p in sorted(paths):
        m = re.search(r"(i\d)-(skill|noskill)-\d+\.jsonl$", p)
        if not m:
            continue
        res, tools, used = load(p)
        if not res:
            print(f"{p}: no result")
            continue
        u = res.get("usage", {})
        tokens = u.get("input_tokens", 0) + u.get("cache_read_input_tokens", 0) + u.get("cache_creation_input_tokens", 0)
        s = score(m.group(1), res.get("result", ""))
        rows[(m.group(1), m.group(2))].append(
            dict(points=sum(s.values()), s=s, tokens=tokens, cost=res.get("total_cost_usd", 0),
                 secs=res.get("duration_ms", 0) / 1000, turns=res.get("num_turns", 0), skill=used))
        miss = ", ".join(k for k, v in s.items() if not v) or "-"
        print(f"{p}: {sum(s.values())}/6 (missing: {miss}) tokens {tokens/1000:.0f}k "
              f"${res.get('total_cost_usd', 0):.3f} {res.get('duration_ms', 0)/1000:.0f}s skill={'yes' if used else 'no'}")
    print("\nincident  mode     runs  points  tokens  cost     time")
    for (inc, mode), rs in sorted(rows.items()):
        n = len(rs)
        print(f"{inc:9} {mode:8} {n:4}  {sum(r['points'] for r in rs)/n:5.1f}  "
              f"{sum(r['tokens'] for r in rs)/n/1000:5.0f}k  ${sum(r['cost'] for r in rs)/n:.3f}  "
              f"{sum(r['secs'] for r in rs)/n:4.0f}s")


if __name__ == "__main__":
    main(sys.argv[1:])
