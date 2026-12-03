# Trader Skill on Amazon Bedrock AgentCore

This fork adds an Amazon Bedrock AgentCore deployment layer while preserving the upstream
Python tools and all 11 original skill directories. The original skills are portable
Markdown instructions plus Python scripts; the upstream README's examples assume a
Claude-specific skill runner and Alpaca/Interactive Brokers broker connector.

## Runtime contract
- AgentCore Harness loads the original skill directories from this repository's Git source.
- Model inference uses Amazon Nova 2 Lite through the EU geo inference profile
  `eu.amazon.nova-2-lite-v1:0` in `eu-central-1`.
- The Trading 212 adapter is separate and deliberately read-only in the first release.
- The harness must never claim it has executed, changed or cancelled an order.
- All order proposals must pass the original `trader-risk` script and remain drafts for
  manual entry in Trading 212 until a separate server-side execution authorization design
  has been reviewed, tested and explicitly enabled.

## Repository integrity
- Do not rewrite original data-processing Python scripts without tests.
- Configure `SEC_USER_AGENT` with an identifying name and email before invoking SEC scripts.
- Preserve the `trader/` working data contract documented in the upstream README.
- Never commit API credentials or user portfolio data.
