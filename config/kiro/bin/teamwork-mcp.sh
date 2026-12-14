#!/usr/bin/env bash
set -euo pipefail

TW_MCP_BEARER_TOKEN="$(op read 'op://Employee/Teamwork MCP/credential')"
TW_MCP_SERVER_URL="$(op read 'op://Employee/Teamwork MCP/url')"
export TW_MCP_BEARER_TOKEN TW_MCP_SERVER_URL

exec docker run -i --rm \
  -e TW_MCP_BEARER_TOKEN \
  -e TW_MCP_SERVER_URL \
  ghcr.io/teamwork/mcp:latest "$@"
