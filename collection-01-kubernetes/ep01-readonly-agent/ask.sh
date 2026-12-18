#!/usr/bin/env bash
# Ask the read-only agent a question. Runs Claude Code headless with this folder's profile only:
# its settings, its CLAUDE.md, no MCP servers, no user-level config.
set -euo pipefail
cd "$(dirname "$0")"
exec claude -p "$*" --setting-sources project --strict-mcp-config --mcp-config '{"mcpServers":{}}' \
  --allowedTools "Bash(kubectl get:*) Bash(kubectl describe:*) Bash(kubectl logs:*) Bash(kubectl events:*) Bash(kubectl top:*) Bash(kubectl auth can-i:*)" \
  --output-format stream-json --verbose
