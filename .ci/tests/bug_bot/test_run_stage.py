import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

TESTS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TESTS))
SCRIPTS = Path(__file__).resolve().parents[3] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))
sys.path.insert(0, str(SCRIPTS / "staging"))

import reads as preflight_reads
import run_stage
import stage

from bug_bot.support import jsonl


def flag_values(command, flag):
    values = command[command.index(flag) + 1 :]

    return values[
        : next((index for index, value in enumerate(values) if value.startswith("--")), len(values))
    ]


class RunStageTests(unittest.TestCase):
    def test_finished_run_reports_usage_and_structured_output(self) -> None:
        text = jsonl(
            {"type": "assistant", "message": {"content": [], "usage": {"input_tokens": 7}}},
            {
                "type": "result",
                "subtype": "success",
                "is_error": False,
                "num_turns": 3,
                "total_cost_usd": 0.5,
                "usage": {"input_tokens": 100, "output_tokens": 50},
                "structured_output": {"outcome": "diagnosis"},
            },
        )

        run = run_stage.summarise_run(text)

        self.assertEqual(run["billable_tokens"], 150)
        self.assertEqual(run["first_turn_usage"], {"input_tokens": 7})
        self.assertEqual(run["structured_output"], {"outcome": "diagnosis"})

    def test_capped_run_keeps_last_notes(self) -> None:
        text = jsonl(
            {
                "type": "assistant",
                "message": {
                    "content": [{"type": "text", "text": "Likely in ball.gd"}],
                    "usage": {},
                },
            },
            {"type": "result", "subtype": "error_max_budget_usd", "is_error": False, "usage": {}},
        )

        run = run_stage.summarise_run(text)

        self.assertIsNone(run["structured_output"])
        self.assertEqual(run["partial_text"], "Likely in ball.gd")

    def test_run_out_of_time_is_stopped_and_keeps_its_notes(self) -> None:
        notes = jsonl(
            {
                "type": "assistant",
                "message": {"content": [{"type": "text", "text": "Likely in ball.gd"}]},
            }
        )
        script = (
            f"import time; print({notes!r}, flush=True); "
            "print('cut off', end='', flush=True); time.sleep(60)"
        )

        with tempfile.TemporaryDirectory() as folder:
            prompt = Path(folder) / "prompt.md"
            prompt.write_text("prompt")
            completed, timed_out = run_stage.run_claude(
                [sys.executable, "-c", script],
                prompt,
                dict(os.environ),
                folder,
                lambda line: None,
                1,
            )

        run = run_stage.summarise_run(completed.stdout, timed_out)

        self.assertTrue(timed_out)
        self.assertEqual((run["subtype"], run["failed"]), ("timed_out", False))
        self.assertEqual(run["partial_text"], "Likely in ball.gd")

    def test_run_counts_as_failed_when_time_ran_out_before_it_said_anything(self) -> None:
        run = run_stage.summarise_run(
            jsonl({"type": "system", "subtype": "init", "model": "claude"}), timed_out=True
        )

        self.assertEqual((run["subtype"], run["failed"]), ("stalled", True))

    def test_run_that_ends_with_no_result_has_no_record(self) -> None:
        self.assertIsNone(run_stage.summarise_run(""))

    def test_finished_run_lacks_answer_when_structured_output_is_missing(self) -> None:
        finished = {"failed": False, "subtype": "success", "structured_output": None}

        self.assertTrue(run_stage.lacks_answer(finished))
        self.assertFalse(run_stage.lacks_answer({**finished, "structured_output": {}}))
        self.assertFalse(run_stage.lacks_answer({**finished, "subtype": "error_max_turns"}))


class StageTests(unittest.TestCase):
    def test_agent_definition_keeps_only_stage_tools(self) -> None:
        text = (
            "---\nname: x\ndescription: Finds causes.\n"
            "tools: Read, Bash, Grep\nmodel: sonnet\n---\n\nBody."
        )

        self.assertEqual(
            stage.agent_definition(text, ["Read", "Grep"]),
            {
                "description": "Finds causes.",
                "prompt": "Body.",
                "tools": ["Read", "Grep", "StructuredOutput", "Skill"],
                "model": "sonnet",
            },
        )

    def test_stage_tools_leave_out_shell(self) -> None:
        self.assertNotIn("Bash", stage.stage_tools())

    def test_dispatcher_path_points_at_staged_folder(self) -> None:
        text = stage.point_at_staged_copy(
            "read /home/josh/gamedev/volley-ai/ai/godot-quirks.md", Path("/staged")
        )

        self.assertEqual(text, "read /staged/ai/godot-quirks.md")


class CommandTests(unittest.TestCase):
    def test_built_command_gives_analysis_stage_no_shell_and_no_wide_read_rule(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            staged = Path(folder) / "staged"
            staged.mkdir()
            (staged / "agents.json").write_text("{}")
            command = run_stage.build_command("root-cause", staged, Path(folder), "5", "1")

        self.assertNotIn("Bash", flag_values(command, "--tools")[0])
        self.assertEqual(flag_values(command, "--allowedTools"), ["Skill"])
        self.assertIn("Read(//proc/**)", flag_values(command, "--disallowedTools"))
        self.assertEqual(flag_values(command, "--permission-prompts"), ["none"])
        self.assertEqual(flag_values(command, "--setting-sources"), ["user,project"])
        self.assertEqual(flag_values(command, "--add-dir"), [str(Path(folder))])
        self.assertEqual(
            flag_values(command, "--settings"), [str(run_stage.BOT_DIR / "settings.json")]
        )

    def test_only_fix_stage_starts_tool_server_on_its_workspace(self) -> None:
        self.assertEqual(run_stage.server_flags("root-cause", Path("/checkout")), [])

        flag, configuration = run_stage.server_flags("fix", Path("/checkout"))
        server = json.loads(configuration)["mcpServers"]["suite"]

        self.assertEqual(flag, "--mcp-config")
        self.assertTrue(Path(server["args"][0]).is_file())
        self.assertEqual(server["args"][1], "/checkout")

    def test_fix_stage_edits_only_game_folders_and_has_no_shell(self) -> None:
        flags = run_stage.permission_flags("fix", Path("/checkout"))

        self.assertNotIn("Bash", flag_values(flags, "--tools")[0])
        self.assertEqual(
            flag_values(flags, "--allowedTools"),
            [
                "Skill",
                "mcp__suite__run_tests",
                "Edit(//checkout/scripts/**)",
                "Edit(//checkout/scenes/**)",
                "Edit(//checkout/resources/**)",
                "Edit(//checkout/tests/unit/**)",
                "Edit(//checkout/tests/integration/**)",
            ],
        )

    def test_read_check_command_carries_same_agent_and_sources(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            staged = Path(folder) / "staged"
            staged.mkdir()
            (staged / "agents.json").write_text('{"root-cause-analyst": {}}')
            command = preflight_reads.check_command("root-cause", staged, Path(folder), "probe")

        self.assertEqual(flag_values(command, "--setting-sources"), ["user,project"])
        self.assertEqual(flag_values(command, "--agent"), ["root-cause-analyst"])
        self.assertEqual(flag_values(command, "--agents"), ['{"root-cause-analyst": {}}'])


if __name__ == "__main__":
    unittest.main()
