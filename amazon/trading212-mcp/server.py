"""Read-only Trading 212 Public API v0 MCP service.

No order creation, amendment, cancellation or other write endpoints are exposed.
Use only Invest/Stocks ISA API access. Keep credentials in an external secret store.
"""
from __future__ import annotations

import base64
import json
import os
import urllib.error
import urllib.parse
import urllib.request
from typing import Any

from dotenv import load_dotenv
from mcp.server.fastmcp import FastMCP

load_dotenv()
mcp = FastMCP("trading212-readonly", host="0.0.0.0", port=8000, stateless_http=True)

BASE_URLS = {
    "demo": "https://demo.trading212.com/api/v0",
    "live": "https://live.trading212.com/api/v0",
}


class Trading212Error(RuntimeError):
    """Safe-to-display Trading 212 API error."""


def _request(path: str, query: dict[str, str] | None = None) -> Any:
    env = os.getenv("T212_ENV", "demo").strip().lower()
    if env not in BASE_URLS:
        raise Trading212Error("T212_ENV must be 'demo' or 'live'.")
    key = os.getenv("T212_API_KEY", "")
    secret = os.getenv("T212_API_SECRET", "")
    if not key or not secret:
        raise Trading212Error("Trading 212 API credentials are not configured.")
    # Explicit allowlist ensures this service can only issue GET calls to known paths.
    allowed_paths = {
        "/equity/account/summary",
        "/equity/positions",
        "/equity/orders",
        "/equity/metadata/instruments",
    }
    if path not in allowed_paths:
        raise Trading212Error("Endpoint is not permitted by this read-only adapter.")
    url = BASE_URLS[env] + path
    if query:
        url += "?" + urllib.parse.urlencode(query)
    token = base64.b64encode(f"{key}:{secret}".encode()).decode()
    req = urllib.request.Request(
        url,
        headers={
            "Authorization": f"Basic {token}",
            "Accept": "application/json",
            "User-Agent": "maytaez-trader-agentcore/0.1",
        },
        method="GET",
    )
    try:
        with urllib.request.urlopen(req, timeout=20) as response:
            raw = response.read()
            return json.loads(raw.decode("utf-8")) if raw else {}
    except urllib.error.HTTPError as exc:
        # Avoid returning request headers or credentials to the model/logs.
        detail = exc.read(512).decode("utf-8", errors="replace")
        raise Trading212Error(f"Trading 212 HTTP {exc.code}: {detail}") from exc
    except urllib.error.URLError as exc:
        raise Trading212Error(f"Trading 212 connection failed: {exc.reason}") from exc


@mcp.tool()
def get_account_summary() -> dict:
    """Read cash, equity and account-currency summary."""
    return _request("/equity/account/summary")


@mcp.tool()
def get_positions() -> list | dict:
    """Read open equity positions."""
    return _request("/equity/positions")


@mcp.tool()
def get_pending_orders() -> list | dict:
    """Read pending equity orders; does not change them."""
    return _request("/equity/orders")


@mcp.tool()
def find_instrument(search_text: str) -> list | dict:
    """Find broker instrument metadata by ticker or name substring."""
    if not search_text or len(search_text) > 80:
        raise ValueError("search_text must contain 1 to 80 characters.")
    instruments = _request("/equity/metadata/instruments")
    needle = search_text.casefold()
    if isinstance(instruments, list):
        return [
            row for row in instruments
            if needle in str(row.get("ticker", "")).casefold()
            or needle in str(row.get("name", "")).casefold()
            or needle in str(row.get("shortName", "")).casefold()
        ][:30]
    return instruments


if __name__ == "__main__":
    mcp.run(transport="streamable-http")
