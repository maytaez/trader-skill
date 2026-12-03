#!/usr/bin/env bash
set -euo pipefail

REGION="eu-central-1"
REPO_URL="https://github.com/maytaez/trader-skill"
HARNESS_NAME="trader-agent"
PROJECT_NAME="trader-skill-agentcore"

if ! command -v agentcore >/dev/null 2>&1; then
  echo "Install the AgentCore CLI using the current AWS documentation first." >&2
  exit 1
fi

# Start in repository root (the directory containing this script's parent).
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# AgentCore Harness supports Git skill sources. The repository contains all 11 Skill.md
# directories. The broker directory will later be replaced with the T212-local skill or
# kept read-only. Until that replacement is committed, don't attach upstream broker skill.
SKILLS='[
  {"gitUrl":"https://github.com/maytaez/trader-skill","path":"trader-copycat"},
  {"gitUrl":"https://github.com/maytaez/trader-skill","path":"trader-news"},
  {"gitUrl":"https://github.com/maytaez/trader-skill","path":"trader-budget"},
  {"gitUrl":"https://github.com/maytaez/trader-skill","path":"trader-pelosi"},
  {"gitUrl":"https://github.com/maytaez/trader-skill","path":"trader-analyst"},
  {"gitUrl":"https://github.com/maytaez/trader-skill","path":"trader-screener"},
  {"gitUrl":"https://github.com/maytaez/trader-skill","path":"trader-risk"},
  {"gitUrl":"https://github.com/maytaez/trader-skill","path":"trader-tax"},
  {"gitUrl":"https://github.com/maytaez/trader-skill","path":"trader-alerts"},
  {"gitUrl":"https://github.com/maytaez/trader-skill","path":"trader-rebalance"}
]'

cat <<'EOF'
This script intentionally stops before harness creation because the Trading 212 MCP
server must first be deployed behind authenticated HTTPS ingress and the exact MCP tool
registration schema must be confirmed for your AgentCore CLI version.

Next:
  1. Deploy amazon/trading212-mcp securely (see amazon/README.md).
  2. Confirm the endpoint and auth configuration.
  3. Run agentcore add harness --help and configure the model, Git skills, and MCP tool
     using the currently installed CLI schema.
  4. Deploy only after checking AWS IAM permissions, model access, networking and logs.
EOF
echo "Region: $REGION"
echo "Harness: $HARNESS_NAME"
echo "Project: $PROJECT_NAME"
echo "Git skills JSON prepared: $SKILLS"
