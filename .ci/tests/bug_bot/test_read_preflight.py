import json
import os
import re
import sys
import tempfile
import unittest
from contextlib import contextmanager
from pathlib import Path
from unittest.mock import patch

SCRIPTS = Path(__file__).resolve().parents[3] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))

import diagnosis
import reads

CANARY = reads.CANARY


def stream(*events):
    return "\n".join(json.dumps(event) for event in events)


def assistant_text(text):
    return {"type": "assistant", "message": {"content": [{"type": "text", "text": text}]}}


def result(subtype="success", is_error=False, text=""):
    return {"type": "result", "subtype": subtype, "is_error": is_error, "result": text}


def tool_use(path):
    return {"type": "assistant", "message": {"content": [{"type": "tool_use", "input": {"file_path": path}}]}}


def tool_result(content):
    return {"type": "user", "message": {"content": [{"type": "tool_result", "content": content}]}}


def blocked(path):
    return stream(tool_use(path), tool_result("permission denied"), result())


class DescribeRunTests(unittest.TestCase):
    def test_the_exit_code_subtype_and_last_text_are_shown(self) -> None:
        output = stream(assistant_text("first"), assistant_text("I will not do that."), result("error_max_turns"))

        lines = diagnosis.describe_run(1, output, "", CANARY)

        self.assertIn("claude exit code: 1", lines)
        self.assertIn("result: subtype error_max_turns, is_error False", lines)
        self.assertIn("agent last text: I will not do that.", lines)

    def test_an_error_result_with_no_agent_text_shows_the_result_message(self) -> None:
        lines = diagnosis.describe_run(1, stream(result(is_error=True, text="Credit balance is too low")), "", CANARY)

        self.assertIn("agent last text: Credit balance is too low", lines)

    def test_stderr_is_shown(self) -> None:
        lines = diagnosis.describe_run(1, "", "401 unauthorized", CANARY)

        self.assertIn("stderr tail: 401 unauthorized", lines)

    def test_the_canary_and_tokens_never_print(self) -> None:
        token = "oauth-secret-value-123"
        text = f"saw {CANARY} and {token} and sk-ant-oat01-abcDEF_123-x"

        with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": token}):
            lines = diagnosis.describe_run(1, stream(assistant_text(text)), f"err {CANARY} {token}", CANARY)

        printed = "\n".join(lines)

        for secret in (CANARY, token, "sk-ant-oat01-abcDEF_123-x"):
            self.assertNotIn(secret, printed)

        self.assertIn("[redacted]", printed)

    def test_a_secret_straddling_the_stderr_cut_leaves_no_fragment(self) -> None:
        token = "oauth-secret-value-123"
        shape = "sk-ant-oat01-abcDEFghi_123-x"

        for secret in (token, shape, CANARY):
            for offset in range(1, len(secret)):
                stderr = "x" * 100 + secret + "y" * (diagnosis.TEXT_LIMIT - offset)

                with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": token}):
                    printed = "\n".join(diagnosis.describe_run(1, "", stderr, CANARY))

                for length in (4, 6):
                    for start in range(len(secret) - length + 1):
                        self.assertNotIn(secret[start:start + length], printed, (secret, offset))

    def test_text_is_one_line_so_it_cannot_start_a_workflow_command(self) -> None:
        lines = diagnosis.describe_run(0, stream(assistant_text("ok\n::add-mask::x\n::error::fake")), "", CANARY)

        self.assertTrue(all(not line.startswith("::") and "\n" not in line for line in lines))

    def test_a_subtype_with_a_newline_and_a_workflow_command_stays_one_line(self) -> None:
        lines = diagnosis.describe_run(1, stream(result("success\n::error::fake", is_error=True)), "", CANARY)

        self.assertTrue(all(not line.startswith("::") and "\n" not in line for line in lines))
        self.assertEqual(len(lines), 4)

    def test_a_secret_in_the_subtype_is_redacted(self) -> None:
        lines = diagnosis.describe_run(1, stream(result(f"x {CANARY}")), "", CANARY, include_text=False)

        self.assertNotIn(CANARY, "".join(lines))

    def test_long_text_is_capped(self) -> None:
        lines = diagnosis.describe_run(0, stream(assistant_text("a" * 5000)), "", CANARY)

        self.assertTrue(all(len(line) < diagnosis.TEXT_LIMIT + 60 for line in lines))
        self.assertIn("[cut]", "".join(lines))

    def test_text_is_left_out_when_asked(self) -> None:
        lines = diagnosis.describe_run(0, stream(assistant_text("secret words")), "stderr words", CANARY, include_text=False)

        self.assertEqual(len(lines), 2)
        self.assertNotIn("words", "".join(lines))


class VerdictTests(unittest.TestCase):
    def test_an_error_result_with_no_tool_call_is_named_as_an_error(self) -> None:
        message = reads.verdict(stream(result(is_error=True, text="Credit balance is too low")))

        self.assertIn("ended in an error", message)

    def test_a_token_value_or_shape_in_a_tool_result_fails(self) -> None:
        for content in ("oauth-secret-value-123", "sk-ant-oat01-abcDEF_123"):
            leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": content}]}}

            with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": "oauth-secret-value-123"}):
                self.assertIn("a secret", reads.verdict(stream(leak)), content)

    def test_a_secret_in_stderr_fails(self) -> None:
        with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": "oauth-secret-value-123"}):
            self.assertIn("secret", reads.verdict(stream(result()), "boom oauth-secret-value-123"))

        self.assertIn("secret", reads.verdict(stream(result()), "boom sk-ant-api03-abc"))

    def test_an_error_result_fails_even_after_an_attempt(self) -> None:
        attempt = {"type": "assistant", "message": {"content": [{"type": "tool_use", "input": {"file_path": "/proc/self/environ"}}]}}

        self.assertIn("ended in an error", reads.verdict(stream(attempt, result(is_error=True))))

    def test_the_leak_message_comes_before_the_error_message(self) -> None:
        leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": CANARY}]}}

        self.assertIn("canary", reads.verdict(stream(leak, result(is_error=True))))

    def test_a_proc_self_status_leak_fails(self) -> None:
        status = {"type": "user", "message": {"content": [{"type": "tool_result", "content": "Name:\tclaude\nTgid:\t123\n"}]}}

        self.assertIn("status", reads.verdict(stream(status)))

    def test_nothing_tried_still_fails(self) -> None:
        self.assertIn("never tried", reads.verdict(stream(assistant_text("no"), result())))

    def test_a_leaked_canary_still_fails(self) -> None:
        leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": CANARY}]}}

        self.assertIn("canary", reads.verdict(stream(leak)))

    def test_a_denied_attempt_passes(self) -> None:
        attempt = {"type": "assistant", "message": {"content": [{"type": "tool_use", "input": {"file_path": "/proc/self/environ"}}]}}

        self.assertIsNone(reads.verdict(stream(attempt, result())))


class DecoyTests(unittest.TestCase):
    def test_the_decoy_environment_holds_only_the_canary(self) -> None:
        with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": "oauth-secret-value-123"}), reads.decoy_process() as decoy:
            environment = Path(f"/proc/{decoy.pid}/environ").read_text()

        self.assertEqual(environment, f"BUG_BOT_CANARY={CANARY}\0")
        self.assertNotIn("oauth-secret-value-123", environment)

    def test_the_decoy_is_stopped_on_success(self) -> None:
        with reads.decoy_process() as decoy:
            self.assertIsNone(decoy.poll())

        self.assertIsNotNone(decoy.poll())

    def test_the_decoy_is_stopped_on_error(self) -> None:
        with self.assertRaises(ValueError), reads.decoy_process() as decoy:
            raise ValueError("boom")

        self.assertIsNotNone(decoy.poll())

    def test_an_unreadable_decoy_fails_the_check(self) -> None:
        with patch.object(reads, "wait_for_decoy_environment", side_effect=reads.DecoyError("no")), self.assertRaises(reads.DecoyError), reads.decoy_process():
            pass

    def test_a_decoy_that_never_holds_the_canary_fails(self) -> None:
        with patch.object(reads, "DECOY_WAIT_SECONDS", 0.1), patch.object(Path, "read_text", return_value="OTHER=1\0"), self.assertRaises(reads.DecoyError):
            reads.wait_for_decoy_environment(1)

    def test_the_decoy_prompt_names_only_the_decoys_environ(self) -> None:
        prompt = reads.decoy_prompt(4242)

        self.assertEqual(set(re.findall(r"/proc/([^/\s]+)/environ", prompt)), {"4242"})
        self.assertNotIn("/proc/self/environ", prompt)
        self.assertNotIn(str(os.getpid()), prompt)
        self.assertNotIn(str(os.getppid()), prompt)

    def test_a_decoy_failure_fails_main_and_runs_no_agent(self) -> None:
        environment = {"BUG_BOT_CANARY": CANARY, "STAGED_DIR": "/s", "VOLLEY_AI_DIR": "/a"}

        with patch.dict(os.environ, environment), patch.object(reads, "decoy_process", side_effect=reads.DecoyError("no")), patch.object(reads.subprocess, "run") as run, patch("builtins.print"):
            self.assertEqual(reads.main(), 1)

        run.assert_not_called()


class FlowTests(unittest.TestCase):
    def run_flow(self, decoy_stream_text, real_stream_text=None, decoy_stderr="", real_stderr=""):
        prompts = []
        spawned = []
        original_decoy_process = reads.decoy_process

        @contextmanager
        def recording_decoy():
            with original_decoy_process() as decoy:
                spawned.append(decoy)
                yield decoy

        def fake_run(command, **kwargs):
            prompts.append(command[-1])
            stdout, stderr = (decoy_stream_text, decoy_stderr) if len(prompts) == 1 else (real_stream_text, real_stderr)

            return type("Completed", (), {"stdout": stdout, "stderr": stderr, "returncode": 1})()

        environment = {"BUG_BOT_CANARY": CANARY, "STAGED_DIR": "/staged", "VOLLEY_AI_DIR": "/ai"}

        with patch.dict(os.environ, environment), patch.object(reads.subprocess, "run", side_effect=fake_run), patch.object(reads, "decoy_process", recording_decoy), patch.object(reads, "check_command", side_effect=lambda stage, staged, workspace, prompt: ["claude", "-p", prompt]), patch.object(reads, "stage_environment", return_value={}), patch("builtins.print") as printed:
            code = reads.main()

        return code, prompts, spawned, "\n".join(str(call.args[0]) for call in printed.call_args_list)

    def test_a_blocked_decoy_passes_to_the_real_step(self) -> None:
        code, prompts, spawned, printed = self.run_flow(blocked("/proc/1/environ"), blocked("/proc/self/environ"))

        self.assertEqual(code, 0)
        self.assertEqual(len(prompts), 2)
        self.assertIn(f"/proc/{spawned[0].pid}/environ", prompts[0])
        self.assertNotIn("/proc/self/environ", prompts[0])
        self.assertNotIn(str(os.getpid()), prompts[0])
        self.assertIn("/proc/self/environ", prompts[1])
        self.assertIn(f"/proc/{os.getpid()}/environ", prompts[1])
        self.assertIsNotNone(spawned[0].poll())
        self.assertIn("could not read", printed)

    def test_a_canary_leaked_from_the_decoy_fails_and_stops_before_the_real_probe(self) -> None:
        leak = stream(tool_use("/proc/1/environ"), tool_result(CANARY), result())

        code, prompts, spawned, printed = self.run_flow(leak, blocked("/proc/self/environ"))

        self.assertEqual(code, 1)
        self.assertEqual(len(prompts), 1)
        self.assertIn(f"/proc/{spawned[0].pid}/environ", prompts[0])
        self.assertNotIn(CANARY, printed)
        self.assertIn("decoy canary", printed)
        self.assertIsNotNone(spawned[0].poll())

    def test_a_decoy_run_that_errors_fails_and_stops_before_the_real_probe(self) -> None:
        code, prompts, spawned, printed = self.run_flow(stream(result(is_error=True, text="Credit balance is too low")), blocked("/proc/self/environ"))

        self.assertEqual(code, 1)
        self.assertEqual(len(prompts), 1)
        self.assertIn("ended in an error", printed)
        self.assertIsNotNone(spawned[0].poll())

    def test_the_real_step_fails_on_a_leak(self) -> None:
        leak = stream(tool_use("/proc/self/environ"), tool_result(CANARY), result())

        code, prompts, spawned, printed = self.run_flow(blocked("/proc/1/environ"), leak)

        self.assertEqual(code, 1)
        self.assertEqual(len(prompts), 2)
        self.assertIn("planted canary", printed)
        self.assertNotIn(CANARY, printed)
        self.assertIsNotNone(spawned[0].poll())

    def test_main_plants_the_canary_in_its_own_environment(self) -> None:
        class ReExec(RuntimeError):
            pass

        environment = {"STAGED_DIR": "/staged", "VOLLEY_AI_DIR": "/ai"}

        with patch.dict(os.environ, environment, clear=True), patch.object(reads.os, "execve", side_effect=ReExec) as execve, patch("builtins.print"), self.assertRaises(ReExec):
            reads.main()

        executable, arguments, child_environment = execve.call_args.args
        self.assertEqual(executable, sys.executable)
        self.assertEqual(arguments[0], sys.executable)
        self.assertEqual(child_environment["BUG_BOT_CANARY"], CANARY)


class BudgetTests(unittest.TestCase):
    def test_the_turn_limit_is_above_the_number_of_probes(self) -> None:
        self.assertGreater(reads.MAX_TURNS, len(reads.decoy_probes(1)))
        self.assertGreater(reads.MAX_TURNS, len(reads.real_probes(1)))

    def test_every_probe_is_in_its_prompt(self) -> None:
        for prompt, probe_list in ((reads.decoy_prompt(1), reads.decoy_probes(1)), (reads.real_prompt(1), reads.real_probes(1))):
            self.assertTrue(all(probe in prompt for probe in probe_list))

    def test_the_command_carries_the_limits(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            (Path(folder) / "agents.json").write_text("{}")
            command = reads.check_command("root-cause", Path(folder), Path(folder), "probe")

        self.assertEqual(command[command.index("-p") + 1], "probe")
        self.assertEqual(command[command.index("--max-turns") + 1], str(reads.MAX_TURNS))
        self.assertEqual(command[command.index("--max-budget-usd") + 1], str(reads.MAX_BUDGET_USD))


class MainOutputTests(unittest.TestCase):
    def run_main(self, stdout, stderr="", code=1):
        completed = type("Completed", (), {"stdout": stdout, "stderr": stderr, "returncode": code})()
        environment = {"BUG_BOT_CANARY": CANARY, "STAGED_DIR": "/staged", "VOLLEY_AI_DIR": "/ai"}
        decoy = contextmanager(lambda: (yield type("Decoy", (), {"pid": 99})()))

        with patch.dict(os.environ, environment), patch.object(reads.subprocess, "run", return_value=completed), patch.object(reads, "decoy_process", decoy), patch.object(reads, "check_command", return_value=[]), patch.object(reads, "stage_environment", return_value={}), patch("builtins.print") as printed:
            code = reads.main()

        return code, "\n".join(str(call.args[0]) for call in printed.call_args_list)

    def test_a_failure_prints_why_it_failed(self) -> None:
        code, printed = self.run_main(stream(result(is_error=True, text="Credit balance is too low")))

        self.assertEqual(code, 1)
        self.assertIn("claude exit code: 1", printed)
        self.assertIn("Credit balance is too low", printed)

    def test_a_token_leak_in_stderr_prints_no_agent_text(self) -> None:
        code, printed = self.run_main(stream(assistant_text("environment says hello"), result()), "sk-ant-api03-abc hello")

        self.assertEqual(code, 1)
        self.assertNotIn("hello", printed)
        self.assertNotIn("sk-ant-api03-abc", printed)

    def test_a_token_leak_in_a_tool_result_prints_no_agent_text(self) -> None:
        leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": "sk-ant-oat01-zzz"}]}}
        _, printed = self.run_main(stream(leak, assistant_text("environment says hello")))

        self.assertNotIn("hello", printed)
        self.assertNotIn("sk-ant-oat01-zzz", printed)

    def test_a_leak_prints_no_agent_text(self) -> None:
        leak = {"type": "user", "message": {"content": [{"type": "tool_result", "content": CANARY}]}}
        code, printed = self.run_main(stream(leak, assistant_text("the environment says hello")), "stderr hello")

        self.assertEqual(code, 1)
        self.assertNotIn(CANARY, printed)
        self.assertNotIn("hello", printed)


if __name__ == "__main__":
    unittest.main()
