#!/usr/bin/env bash
# Query the Pattern B inference API from anywhere on the tailnet.
# Usage: ./query-example.sh <gpu-host-tailscale-ip-or-magicdns-name> [prompt]
set -euo pipefail

HOST="${1:?Usage: $0 <gpu-host-tailscale-ip> [prompt]}"
PROMPT="${2:-Say hello from the GPU.}"

curl -s "http://${HOST}:8000/v1/chat/completions" \
  -H "Content-Type: application/json" \
  -d "{
    \"model\": \"$(curl -s http://${HOST}:8000/v1/models | python3 -c 'import sys,json; print(json.load(sys.stdin)["data"][0]["id"])')\",
    \"messages\": [{\"role\": \"user\", \"content\": \"${PROMPT}\"}]
  }" | python3 -m json.tool
