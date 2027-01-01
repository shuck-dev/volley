import sys
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "account"))

import usage_limit

from bug_bot.support import jsonl, result


def limit_event(status, **information):
    return {"type": "rate_limit_event", "rate_limit_info": {"status": status, **information}}


class UsageLimitTests(unittest.TestCase):
    def test_failed_run_with_rejected_event_counts_as_spent(self) -> None:
        stream = jsonl(limit_event("rejected"), result(is_error=True))

        self.assertTrue(usage_limit.is_limit_spent(stream))

    def test_run_with_rejected_event_and_no_result_counts_as_spent(self) -> None:
        self.assertTrue(usage_limit.is_limit_spent(jsonl(limit_event("rejected")) + "\ncut off"))

    def test_failed_run_with_code_429_and_no_event_counts_as_spent(self) -> None:
        stream = jsonl({**result(is_error=True), "api_error_status": 429})

        self.assertTrue(usage_limit.is_limit_spent(stream))

    def test_successful_run_is_not_spent_when_overage_covers_rejected_limit(self) -> None:
        stream = jsonl(limit_event("rejected"), result())

        self.assertFalse(usage_limit.is_limit_spent(stream))

    def test_failed_run_on_extra_usage_is_not_spent_after_rejected_event(self) -> None:
        stream = jsonl(limit_event("rejected", isUsingOverage=True), result(is_error=True))

        self.assertFalse(usage_limit.is_limit_spent(stream))

    def test_run_on_extra_usage_with_no_result_is_not_spent(self) -> None:
        self.assertFalse(
            usage_limit.is_limit_spent(jsonl(limit_event("rejected", isUsingOverage=True)))
        )

    def test_run_on_extra_usage_ending_in_code_429_counts_as_spent(self) -> None:
        stream = jsonl(
            limit_event("rejected", isUsingOverage=True),
            {**result(is_error=True), "api_error_status": 429},
        )

        self.assertTrue(usage_limit.is_limit_spent(stream))

    def test_failed_run_not_using_extra_usage_counts_as_spent_after_rejected_event(self) -> None:
        stream = jsonl(limit_event("rejected", isUsingOverage=False), result(is_error=True))

        self.assertTrue(usage_limit.is_limit_spent(stream))

    def test_failed_run_is_not_spent_when_only_overage_is_rejected(self) -> None:
        stream = jsonl(
            limit_event("allowed_warning", overageStatus="rejected"), result(is_error=True)
        )

        self.assertFalse(usage_limit.is_limit_spent(stream))

    def test_other_api_error_is_not_spent(self) -> None:
        for code in (401, 500, 529, None):
            with self.subTest(code):
                stream = jsonl({**result(is_error=True), "api_error_status": code})

                self.assertFalse(usage_limit.is_limit_spent(stream))

    def test_run_stopped_at_turn_cap_is_not_spent(self) -> None:
        stream = jsonl(limit_event("rejected"), result(subtype="error_max_turns", is_error=True))

        self.assertFalse(usage_limit.is_limit_spent(stream))


if __name__ == "__main__":
    unittest.main()
