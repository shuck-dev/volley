import contextlib
import http.client
import io
import sys
import unittest
import urllib.request
from pathlib import Path
from unittest.mock import patch

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "claiming"))
sys.path.insert(0, str(SCRIPTS.parents[1] / "scripts" / "clients"))

import broken_runs
import issue_state
import selection


def run_url(number):
    return f"{selection.RUN_ADDRESS_START}{number}"


class FakeLinear:
    """Keep attachments as Linear does, updating one whose address the issue already holds."""

    def __init__(self, attachments=(), failing=None):
        self.attachments = {attachment["url"]: attachment for attachment in attachments}
        self.documents = []
        self.failing = failing

    def __call__(self, api_key, query, variables):
        if query == self.failing:
            raise RuntimeError("Linear request failed: invented")

        if query == broken_runs.MARKS_QUERY:
            return {"issue": {"attachments": {"nodes": list(self.attachments.values())}}}

        if query == issue_state.ATTACH_MUTATION:
            fields = variables["input"]
            self.attachments[fields["url"]] = {
                "id": fields["url"],
                "title": fields["title"],
                "url": fields["url"],
            }

            return {"attachmentCreate": {"success": True}}

        if query == issue_state.DETACH_MUTATION:
            del self.attachments[variables["id"]]

            return {"attachmentDelete": {"success": True}}

        self.documents.append(variables["input"])

        return {"documentCreate": {"success": True}}


class BrokenRunTests(unittest.TestCase):
    def call(self, linear, action):
        with (
            patch.object(broken_runs, "post_graphql", linear),
            patch.object(issue_state, "post_graphql", linear),
            contextlib.redirect_stdout(io.StringIO()) as output,
        ):
            result = action()

        self.output = output.getvalue()

        return result

    def record(self, linear, number):
        return self.call(
            linear, lambda: broken_runs.record_broken_run("key", "issue-1", "SH-1", run_url(number))
        )

    def test_broken_run_is_counted_and_leaves_no_document(self) -> None:
        linear = FakeLinear()

        outcome = self.record(linear, 1)

        self.assertEqual(outcome, "SH-1 has 1 of 3 broken runs.")
        self.assertEqual(linear.documents, [])

    def test_run_counted_twice_counts_once(self) -> None:
        linear = FakeLinear()
        self.record(linear, 1)

        outcome = self.record(linear, 1)

        self.assertEqual(outcome, "SH-1 has 1 of 3 broken runs.")

    def test_third_broken_run_leaves_document_with_last_run_and_clears_count(self) -> None:
        linear = FakeLinear()

        for number in (1, 2, 3):
            self.record(linear, number)

        [document] = linear.documents
        self.assertTrue(document["title"].endswith(selection.BOT_DOCUMENT_SUFFIX))
        self.assertIn(f"({run_url(3)})", document["content"])
        self.assertIn("Delete this document", document["content"])
        self.assertEqual(linear.attachments, {})

    def test_mark_leaves_claim_of_same_run_in_place(self) -> None:
        claim = {"id": run_url(1), "title": "Claimed by the bug bot", "url": run_url(1)}
        linear = FakeLinear([claim])

        self.record(linear, 1)

        self.assertEqual(linear.attachments[run_url(1)], claim)
        self.assertEqual(len(linear.attachments), 2)

    def test_count_ignores_attachment_bot_did_not_make(self) -> None:
        address = "https://example.test/invented"
        linear = FakeLinear(
            [{"id": address, "title": broken_runs.BROKEN_RUN_TITLE, "url": address}]
        )

        outcome = self.record(linear, 1)

        self.assertEqual(outcome, "SH-1 has 1 of 3 broken runs.")

    def test_count_that_cannot_be_read_or_written_is_reported_and_not_raised(self) -> None:
        for name, query in {
            "write": issue_state.ATTACH_MUTATION,
            "read": broken_runs.MARKS_QUERY,
        }.items():
            with self.subTest(name):
                linear = FakeLinear(failing=query)

                outcome = self.record(linear, 1)

                self.assertIn("could not be counted", outcome)
                self.assertIn("::warning::", self.output)

    def test_count_is_reported_and_not_raised_when_linear_answer_is_cut_off_or_malformed(
        self,
    ) -> None:
        cases = {
            "cut off": {"side_effect": http.client.IncompleteRead(b"")},
            "unusable key": {"side_effect": ValueError("Invalid header value b'invented-key'")},
            "malformed": {"return_value": io.BytesIO(b'{"data": {"attachmentCreate": null}}')},
        }
        actions = {
            "record": lambda: broken_runs.record_broken_run("key", "issue-1", "SH-1", run_url(1)),
            "clear": lambda: broken_runs.clear_broken_runs("key", "issue-1", "SH-1"),
        }

        for case, answer in cases.items():
            for name, action in actions.items():
                with (
                    self.subTest(f"{case} on {name}"),
                    patch.object(urllib.request, "urlopen", **answer),
                    contextlib.redirect_stdout(io.StringIO()) as output,
                ):
                    action()

                    self.assertIn("::warning::", output.getvalue())
                    self.assertNotIn("invented-key", output.getvalue())

    def test_count_stays_when_document_cannot_be_written_at_limit(self) -> None:
        linear = FakeLinear(failing=issue_state.DOCUMENT_MUTATION)

        for number in (1, 2, 3):
            self.record(linear, number)

        self.assertEqual(len(linear.attachments), 3)

    def test_count_that_cannot_be_cleared_is_reported_and_not_raised(self) -> None:
        linear = FakeLinear(failing=issue_state.DETACH_MUTATION)
        self.record(linear, 1)

        self.call(linear, lambda: broken_runs.clear_broken_runs("key", "issue-1", "SH-1"))

        self.assertIn("::warning::Could not clear", self.output)


if __name__ == "__main__":
    unittest.main()
