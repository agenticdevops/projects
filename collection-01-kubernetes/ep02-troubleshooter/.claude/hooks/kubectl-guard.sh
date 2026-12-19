#!/usr/bin/env bash
# PreToolUse hook: every Bash command must be read-only kubectl using the agent's own identity.
# Hooks run before permission checks, so this holds even with --dangerously-skip-permissions.
cmd=$(jq -r '.tool_input.command // ""')
deny() { echo "kubectl-guard: $1" >&2; exit 2; }
# No switching identity or cluster, in any form.
echo "$cmd" | grep -Eq 'KUBECONFIG|--kubeconfig|--context|--cluster|--user|--token|--as[= ]|--as-group|\.kube/' \
  && deny "changing kubeconfig, context, user or token is not allowed"
echo "$cmd" | sed -E "s/2>(&1|\/dev\/null)//g" | grep -Eq '\$\(|`|>' && deny "command substitution and redirection are not allowed"
# Split on ; && || | and check every part.
while IFS= read -r part; do
  part=$(echo "$part" | sed -E 's/^[[:space:]]+//')
  [ -z "$part" ] && continue
  case "$part" in
    echo*|head*|tail*|grep*|sort*|wc*) continue ;;   # harmless text filters
    kubectl\ get*|kubectl\ describe*|kubectl\ logs*|kubectl\ events*|kubectl\ top*|kubectl\ auth\ can-i*|kubectl\ api-resources*) continue ;;
    *) deny "only read-only kubectl commands are allowed, got: $part" ;;
  esac
done < <(echo "$cmd" | sed -E 's/(\|\||&&|;|\|)/\n/g')
exit 0
