import contextlib
import io
import os
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

TESTS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TESTS))
SCRIPTS = Path(__file__).resolve().parents[3] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))

import secret_check
import stage_log

from bug_bot.support import jsonl

TOKEN = "sk-ant-oat01-invented_value"
WORKSPACE = Path("/checkout")


def assistant(*blocks):
    return jsonl({"type": "assistant", "message": {"content": list(blocks)}})


def tool_use(name, **inputs):
    return {"type": "tool_use", "name": name, "input": inputs}


def shown(*lines):
    log = stage_log.StageLog("fix", WORKSPACE)

    with contextlib.redirect_stdout(io.StringIO()) as output:
        for line in lines:
            log.show(line)

    return output.getvalue().splitlines()


class StageLogTests(unittest.TestCase):
    def test_log_numbers_each_call_and_names_its_file_or_search(self) -> None:
        lines = shown(
            assistant(tool_use("Read", file_path="/checkout/scripts/ball.gd")),
            assistant(
                tool_use("Grep", pattern="is_held", path="/checkout/scripts"),
                tool_use("StructuredOutput", summary="Done"),
            ),
        )

        self.assertEqual(
            lines,
            [
                "[fix 1] Read scripts/ball.gd",
                "[fix 2] Grep is_held scripts",
                "[fix 3] StructuredOutput",
            ],
        )

    def test_log_leaves_out_model_text_and_file_contents(self) -> None:
        lines = shown(
            assistant({"type": "text", "text": "The flag is wrong."}),
            assistant(
                tool_use(
                    "Edit",
                    file_path="/checkout/scripts/ball.gd",
                    old_string="before",
                    new_string="after",
                )
            ),
            jsonl(
                {
                    "type": "user",
                    "message": {"content": [{"type": "tool_result", "content": "file text"}]},
                }
            ),
        )

        self.assertEqual(lines, ["[fix 1] Edit scripts/ball.gd"])

    def test_log_redacts_secrets(self) -> None:
        with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": "invented-claude-value"}):
            lines = shown(
                assistant(
                    tool_use("Grep", pattern=f"invented-claude-value {TOKEN} {secret_check.CANARY}")
                )
            )

        self.assertEqual(lines, ["[fix 1] Grep [redacted] [redacted] [redacted]"])

    def test_log_keeps_call_on_one_line_when_its_input_holds_workflow_command(self) -> None:
        lines = shown(assistant(tool_use("Grep", pattern="x\n::error::fake\r::add-mask::y")))

        self.assertEqual(lines, ["[fix 1] Grep x ::error::fake ::add-mask::y"])

    def test_log_breaks_up_older_workflow_command(self) -> None:
        self.assertEqual(
            shown(assistant(tool_use("Grep", pattern="##[add-mask]e"))),
            ["[fix 1] Grep ## [add-mask]e"],
        )

    def test_log_drops_characters_it_cannot_print(self) -> None:
        self.assertEqual(
            shown(assistant(tool_use("Grep", pattern="a\ud800b\x1b[8mc"))),
            ["[fix 1] Grep a b [8mc"],
        )

    def test_log_passes_over_line_of_unknown_shape(self) -> None:
        lines = shown(
            "not json",
            "[]",
            jsonl({"type": "assistant", "message": {}}),
            assistant(tool_use("Read")),
        )

        self.assertEqual(lines, ["[fix 1] Read"])


if __name__ == "__main__":
    unittest.main()
