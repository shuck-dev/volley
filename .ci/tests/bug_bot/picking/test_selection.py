import sys
import unittest
from pathlib import Path

TESTS = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(TESTS))
SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))

import selection

from bug_bot.support import make_issue


class SelectionTests(unittest.TestCase):
    def test_only_unassigned_unlinked_undispatched_tech_bug_is_eligible(self) -> None:
        pull_request = {"nodes": [{"url": "https://github.com/shuck-dev/volley/pull/9"}]}
        art_bug = {"nodes": [{"name": "bug", "parent": {"name": "art"}}]}

        self.assertTrue(selection.is_eligible(make_issue()))
        self.assertFalse(selection.is_eligible(make_issue(assignee={"id": "someone"})))
        self.assertFalse(selection.is_eligible(make_issue(attachments=pull_request)))
        self.assertFalse(selection.is_eligible(make_issue(labels=art_bug)))
        self.assertFalse(
            selection.is_eligible(make_issue(state={"id": selection.DISPATCHED_STATE_ID}))
        )

    def test_bug_holding_bot_document_is_skipped(self) -> None:
        tried = make_issue("tried", priority=1, documents={"nodes": [{"id": "document-1"}]})

        ordered = selection.order_candidates([tried, make_issue("fresh")])

        self.assertEqual([issue["identifier"] for issue in ordered], ["fresh"])

    def test_selection_orders_by_priority_then_age_with_no_priority_last(self) -> None:
        issues = [
            make_issue("none", priority=0, created_at="2025-01-01T00:00:00Z"),
            make_issue("low-new", priority=4, created_at="2026-02-01T00:00:00Z"),
            make_issue("urgent", priority=1, created_at="2026-03-01T00:00:00Z"),
            make_issue("low-old", priority=4, created_at="2026-01-01T00:00:00Z"),
        ]

        ordered = [issue["identifier"] for issue in selection.order_candidates(issues)]

        self.assertEqual(ordered, ["urgent", "low-old", "low-new", "none"])


if __name__ == "__main__":
    unittest.main()
