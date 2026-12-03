import os
import unittest
from unittest.mock import patch

import server


class AdapterSafetyTests(unittest.TestCase):
    def test_write_or_unknown_endpoint_is_rejected(self):
        with patch.dict(os.environ, {"T212_API_KEY": "k", "T212_API_SECRET": "s"}, clear=False):
            with self.assertRaises(server.Trading212Error):
                server._request("/equity/orders/")

    def test_missing_credentials_are_rejected(self):
        with patch.dict(os.environ, {"T212_ENV": "demo", "T212_API_KEY": "", "T212_API_SECRET": ""}, clear=False):
            with self.assertRaises(server.Trading212Error):
                server._request("/equity/account/summary")

    def test_invalid_environment_is_rejected(self):
        with patch.dict(os.environ, {"T212_ENV": "production", "T212_API_KEY": "k", "T212_API_SECRET": "s"}, clear=False):
            with self.assertRaises(server.Trading212Error):
                server._request("/equity/account/summary")


if __name__ == "__main__":
    unittest.main()
