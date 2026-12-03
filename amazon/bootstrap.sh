#!/usr/bin/env bash
set -euo pipefail

export AWS_REGION="${AWS_REGION:-eu-central-1}"
PROJECT_NAME="TraderSkillAgentCore"
HARNESS_NAME="trader-agent"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

: "${T212_MCP_URL:?Set T212_MCP_URL to your secured HTTPS MCP endpoint ending in /mcp}"
: "${T212_MCP_TOKEN_ARN:?Set T212_MCP_TOKEN_ARN to the AgentCore Identity API-key credential ARN}"

if ! command -v agentcore >/dev/null 2>&1; then
  echo "Install the current AgentCore CLI: npm install -g @aws/agentcore" >&2
  exit 1
fi
if ! python3 -c 'import yaml' >/dev/null 2>&1; then
  echo "Install PyYAML: python3 -m pip install pyyaml" >&2
  exit 1
fi

cd "$ROOT"
if [ -e "$PROJECT_NAME" ]; then
  echo "Project directory $PROJECT_NAME already exists. Remove it or choose another name." >&2
  exit 1
fi

agentcore create --name "$PROJECT_NAME" --template empty
cd "$PROJECT_NAME"

SYSTEM_PROMPT="$(cat "$ROOT/amazon/system-prompt.md")"
SKILLS="$(cat "$ROOT/amazon/skills.json")"

agentcore add harness \
  --name "$HARNESS_NAME" \
  --model '{"provider":"bedrock","modelId":"eu.amazon.nova-2-lite-v1:0"}' \
  --system-prompt "$SYSTEM_PROMPT" \
  --skills "$SKILLS"

python3 "$ROOT/amazon/configure_harness.py" \
  --harness-file "app/$HARNESS_NAME/harness.yaml" \
  --mcp-url "$T212_MCP_URL" \
  --token-arn "$T212_MCP_TOKEN_ARN"

cat <<EOF
Harness configuration created.
Region: $AWS_REGION
Project: $PROJECT_NAME
Harness: $HARNESS_NAME
Model: eu.amazon.nova-2-lite-v1:0

Review app/$HARNESS_NAME/harness.yaml, then deploy explicitly:
  agentcore deploy
EOF
