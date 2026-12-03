# Amazon AgentCore deployment

This folder adds an Amazon Bedrock AgentCore Harness deployment to the original 11-skill
Trader Skill project. The original Python tools and tests remain unchanged.

## Selected configuration
- AWS Region: `eu-central-1` (Frankfurt)
- Agent runtime: Bedrock AgentCore Harness
- Model: Amazon Nova 2 Lite with EU geo inference profile
  `eu.amazon.nova-2-lite-v1:0`
- Source repository: `https://github.com/maytaez/trader-skill`
- Skills: 10 upstream skills plus a Trading 212-specific replacement broker skill
- Brokerage adapter: Trading 212 Public API v0 via a read-only MCP service
- Order execution: disabled; all tickets are drafts for manual placement

## Design notes
The original repository's 11 skills are markdown instructions plus standalone Python tools.
The ten non-broker skill directories are attached from Git. The upstream broker skill is
not attached because its instructions target Alpaca/Interactive Brokers and their approval
connectors. Instead, `amazon/skills/trader-broker` is attached as the 11th skill. It uses
the same `trader/orders.json` and upstream risk-check workflow but cannot place trades.

Nova 2 Lite uses the Amazon Bedrock Converse API (AgentCore Harness default). Its model ID
for EU geo inference is `eu.amazon.nova-2-lite-v1:0`. Actual access still depends on the
AWS account's model availability and service quotas.

## Prerequisites
- AWS credentials configured locally and permission to create/deploy AgentCore Harness
  resources and the required supporting IAM roles.
- Node.js 20.12+ and current AgentCore CLI:
  `npm install -g @aws/agentcore`
- Python 3.11+ for the MCP service; upstream scripts support Python 3.8+.
- PyYAML for the harness configuration patcher:
  `python3 -m pip install pyyaml`.
- Trading 212 API credentials created in the Trading 212 app. Start with Demo environment.
- A secured HTTPS endpoint for the MCP service, with `/mcp` path reachable from AgentCore.
- A secret `MCP_BEARER_TOKEN` set on the MCP service and the matching value stored in
  AgentCore Identity Token Vault.

## 1. Run the Trading 212 MCP service locally
```bash
cd amazon/trading212-mcp
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```
Set `T212_ENV=demo`, `T212_API_KEY`, `T212_API_SECRET`, and a strong random
`MCP_BEARER_TOKEN` in the local `.env`. Never commit this file. Run:
```bash
uvicorn server:app --host 0.0.0.0 --port 8080
```
The endpoint is `http://localhost:8080/mcp`. Localhost is only for smoke tests; the
deployed endpoint must use HTTPS and authenticated ingress. Inject these values into the
service from AWS Secrets Manager (or equivalent).

## 2. Store the MCP service token in AgentCore Identity
Generate one strong token, configure the exact same value as `MCP_BEARER_TOKEN` on the
MCP service, and register it as an AgentCore Identity API-key credential. Current CLI
versions document `agentcore add credential --type api-key`. For example:
```bash
umask 077
openssl rand -hex 32 > ./trader-mcp-token.txt
agentcore add credential --type api-key --name trader-mcp-token --api-key file://./trader-mcp-token.txt
```
Keep the token file outside Git and delete it securely after credential registration.
Use the credential provider ARN shown by the CLI/AgentCore Identity console as
`T212_MCP_TOKEN_ARN` in the next step. The Trading 212 API key pair stays only in the
MCP service secret store.

## 3. Create and configure the AgentCore Harness
From the repository root:
```bash
export AWS_REGION=eu-central-1
export T212_MCP_URL='https://YOUR-SECURED-MCP-HOST/mcp'
export T212_MCP_TOKEN_ARN='arn:aws:bedrock-agentcore:eu-central-1:ACCOUNT_ID:token-vault/default/apikeycredentialprovider/trader-mcp-token'
bash amazon/bootstrap.sh
```
The script creates an empty AgentCore project, adds a Harness with the Nova 2 Lite EU
profile, attaches all 11 selected skills, and writes a remote MCP tool entry using a
Token Vault reference. It stops before deployment if the URL or credential ARN is absent.
It does not create AWS resources until you explicitly run `agentcore deploy`.

## 4. Deploy and smoke-test
```bash
cd TraderSkillAgentCore
agentcore deploy
agentcore status
agentcore invoke --harness trader-agent --prompt "Summarize my Trading 212 demo account and positions."
```
Use a fresh session for initial testing. Confirm that the four read-only MCP tools appear:
`get_account_summary`, `get_positions`, `get_pending_orders` and `find_instrument`.

## 5. Run tests
From the repository root:
```bash
python -m unittest discover -s tests -v
python -m unittest discover -s amazon/trading212-mcp/tests -v
```

## Safety
The MCP server's explicit path allowlist permits only GET calls to account summary,
positions, pending orders and instrument metadata. There are no write endpoints.
Do not add submit/amend/cancel functionality without a separate server-side authorization
design, order fingerprint approval, idempotency protection, reconciliation, demo end-to-end
tests and an explicit user decision. This is research tooling, not personalized financial advice.
