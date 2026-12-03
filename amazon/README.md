# Amazon AgentCore deployment

This folder contains deployment instructions for the Trader Skill repository.

## Selected configuration
- Region: `eu-central-1` (Frankfurt)
- Agent runtime: Amazon Bedrock AgentCore Harness
- Model: Nova 2 Lite via EU geo inference profile `eu.amazon.nova-2-lite-v1:0`
- Git skill source: `https://github.com/maytaez/trader-skill`
- Skills: all 11 upstream directories, pinned by the selected branch/commit during deployment
- Brokerage: Trading 212 Public API v0, read-only MCP adapter
- Order execution: disabled; create a reviewed ticket for manual placement only

## Important integration design
The original skills are not a Claude-only executable format. They are Agent Skills
(SKILL.md) accompanied by standalone Python scripts. AgentCore Harness can load skills
from Git with `--skills` entries. The original `trader-broker` skill is designed around
Alpaca/IBKR's approval UI. It must not be run unmodified as a Trading 212 order executor.
The Trading 212 broker adapter in this branch replaces its broker instructions while
retaining the upstream risk gate and order-ticket data contract.

## Prerequisites
- AWS account and CLI credentials with permissions for Bedrock, AgentCore Harness and
  required deployment resources.
- Node.js 20.12+ and AgentCore CLI installed according to current AWS documentation.
- Python 3.11+ for the Trading 212 MCP service; Python 3.8+ for upstream scripts.
- Trading 212 API credentials created in the Trading 212 app. Start with Demo credentials.
- A secured HTTPS deployment for the MCP server. Do not expose an unauthenticated public
  endpoint; use authenticated ingress or a supported AgentCore Runtime MCP deployment.
- A suitable SEC user agent, e.g. `SEC_USER_AGENT="Your Name contact@example.com"`.

## Model setup
Nova 2 Lite is invoked through the EU geo inference profile:
`eu.amazon.nova-2-lite-v1:0`.
In `eu-central-1`, the Nova 2 Lite model is available through geo inference and the EU
profile routes among supported EU regions. Do not substitute a guessed in-region model ID.

## Local development
1. Create a virtual environment for `amazon/trading212-mcp`.
2. Install its requirements.
3. Create a local `.env` from `.env.example`, using demo credentials.
4. Run the service locally and test all read endpoints.
5. Deploy it behind secure HTTPS before attaching it to AgentCore Harness.
6. Configure the harness through the AgentCore CLI and use the skill source entries shown
   in `amazon/skills.json`.
7. Review the generated project YAML against current CLI help and AWS documentation before
   deploying; AWS CLI and AgentCore CLI versions evolve.

## Checks
Run upstream tests from repository root:
```bash
python -m unittest discover -s tests -v
```
Run adapter tests:
```bash
python -m unittest discover -s amazon/trading212-mcp/tests -v
```

## Safety boundary
The MCP server implements GET-only reads for Trading 212 account summary, positions,
pending orders and instrument metadata. There are no submit/amend/cancel methods.
Do not add write methods without: server-side authorization, exact order fingerprint
approval, idempotency/duplicate-submit protection, reconciliation, comprehensive demo
tests and an explicit user-controlled deployment change.
