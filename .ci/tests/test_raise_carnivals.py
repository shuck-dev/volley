import io
import sys
import traceback
import unittest
import urllib.error
import urllib.request
from email.message import Message
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / ".github" / "scripts"))

import raise_carnivals

KEY = "lin_api_invented0000"


def echoing_http_error():
    body = io.BytesIO(f"rejected {KEY}".encode())

    return urllib.error.HTTPError(raise_carnivals.LINEAR_URL, 401, "Unauthorized", Message(), body)


class LinearRequestTests(unittest.TestCase):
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
                    raise_carnivals.post_graphql(KEY, "query", {})

                self.assertNotIn(KEY, "".join(traceback.format_exception(raised.exception)))


if __name__ == "__main__":
    unittest.main()
