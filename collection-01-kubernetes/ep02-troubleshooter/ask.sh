#!/usr/bin/env bash
# Ask the troubleshooter one question, headless, with this folder's profile only (its settings, CLAUDE.md,
# skills and hook; no MCP servers, no user-level config). Output: stream-json on stdout.
set -euo pipefail
cd "$(dirname "$0")"
exec claude -p "$*" ${MODEL:+--model "$MODEL"} --setting-sources project --strict-mcp-config --mcp-config '{"mcpServers":{}}' \
  --output-format stream-json --verbose
