import http.client
import io
import ssl
import sys
import traceback
import unittest
import urllib.error
import urllib.request
from email.message import Message
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / ".github" / "scripts" / "clients"))

import call_linear

KEY = "lin_api_invented0000"


def echoing_http_error():
    body = io.BytesIO(f"rejected {KEY}".encode())

    return urllib.error.HTTPError(call_linear.LINEAR_URL, 401, "Unauthorized", Message(), body)


class LinearRequestTests(unittest.TestCase):
    def failure_message(self, error):
        with (
            patch.object(urllib.request, "urlopen", side_effect=error),
            self.assertRaises(RuntimeError) as raised,
        ):
            call_linear.post_graphql(KEY, "query", {})

        return str(raised.exception)

    def test_raised_error_keeps_reason_of_network_failure_without_echoed_key(self) -> None:
        message = self.failure_message(urllib.error.URLError(f"Name or service not known {KEY}"))

        self.assertIn("URLError", message)
        self.assertIn("Name or service not known [redacted]", message)

    def test_raised_error_names_only_type_when_message_can_hold_escaped_key(self) -> None:
        escaped = "lin_api_invented\\x00"
        cases = {
            "RemoteDisconnected": http.client.RemoteDisconnected(escaped),
            "SSLCertVerificationError": ssl.SSLCertVerificationError(escaped),
            "ValueError": ValueError(escaped),
        }

        for name, error in cases.items():
            with self.subTest(name):
                self.assertEqual(self.failure_message(error), f"Linear request failed: {name}")

    def test_raised_error_traceback_holds_no_key(self) -> None:
        cases = {
            "unusable header": {"side_effect": ValueError(f"Invalid header value b'{KEY}'")},
            "refused request": {"side_effect": echoing_http_error()},
            "unreadable body": {"return_value": io.BytesIO(f"<html>{KEY}</html>".encode())},
            "error answer": {"return_value": io.BytesIO(f'{{"errors": ["{KEY}"]}}'.encode())},
        }

        for name, answer in cases.items():
            with self.subTest(name), patch.object(urllib.request, "urlopen", **answer):
                with self.assertRaises(RuntimeError) as raised:
                    call_linear.post_graphql(KEY, "query", {})

                self.assertNotIn(KEY, "".join(traceback.format_exception(raised.exception)))


if __name__ == "__main__":
    unittest.main()
