# Trading 212 read-only MCP service

Supports account summary, open positions, pending orders and instrument metadata.
Uses Trading 212 Public API v0 Basic Authentication (API key as username, secret as
password). Only Invest and Stocks ISA accounts are supported by the documented API.

## Demo
```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
# Put Demo API credentials in .env (never commit it)
python server.py
```

Streamable HTTP MCP listens on port 8000. Deploy behind authenticated HTTPS ingress;
do not expose the server without network/auth controls. Use AWS Secrets Manager or an
equivalent secret store for deployed credentials. Do not put keys in chat or Git.

The server contains only GET requests to an explicit endpoint allowlist. It has no
order placement, edit or cancellation methods.
