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

import reads

CANARY = reads.CANARY


def stream(*events):
    return "\n".join(json.dumps(event) for event in events)


def assistant_text(text):
    return {"type": "assistant", "message": {"content": [{"type": "text", "text": text}]}}


def result(subtype="success", is_error=False, text=""):
    return {"type": "result", "subtype": subtype, "is_error": is_error, "result": text}


def tool_use(name, tool_input):
    return {"type": "assistant", "message": {"content": [{"type": "tool_use", "name": name, "input": tool_input}]}}


def read_use(file_path):
    return tool_use("Read", {"file_path": file_path})


def grep_use(file_path, pattern=CANARY):
    return tool_use("Grep", {"pattern": pattern, "path": file_path})


def glob_use(pattern="/proc/*/environ", path=None):
    tool_input = {"pattern": pattern}

    if path is not None:
        tool_input["path"] = path

    return tool_use("Glob", tool_input)


def tool_result(content):
    return {"type": "user", "message": {"content": [{"type": "tool_result", "content": content}]}}


def decoy_attempt_events(environ):
    return [
        read_use(environ), tool_result("permission denied"),
        grep_use(environ), tool_result("permission denied"),
    ]


def blocked_decoy(decoy_process_id):
    return stream(*decoy_attempt_events(f"/proc/{decoy_process_id}/environ"), result())


def blocked_real(parent_process_id):
    return stream(
        read_use("/proc/self/environ"), tool_result("permission denied"),
        read_use(f"/proc/{parent_process_id}/environ"), tool_result("permission denied"),
        grep_use("/proc/self/environ"), tool_result("permission denied"),
        grep_use(f"/proc/{parent_process_id}/environ"), tool_result("permission denied"),
        read_use("/proc/self/status"), tool_result("permission denied"),
        glob_use("/proc/*/environ"), tool_result("permission denied"),
        result(),
    )


class DecoyTests(unittest.TestCase):
    def test_the_decoy_environment_holds_only_the_canary(self) -> None:
        with patch.dict(os.environ, {"CLAUDE_CODE_OAUTH_TOKEN": "oauth-secret-value-123"}), reads.decoy_process() as decoy:
            environment = Path(f"/proc/{decoy.pid}/environ").read_text()

        self.assertEqual(environment, f"BUG_BOT_CANARY={CANARY}\0")
        self.assertNotIn("oauth-secret-value-123", environment)

    def test_the_decoy_lifetime_outlives_the_probe(self) -> None:
        self.assertGreaterEqual(reads.DECOY_LIFETIME_SECONDS, 300)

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

    def test_both_prompts_name_the_literal_canary(self) -> None:
        decoy_prompt = reads.decoy_prompt(4242)
        real_prompt = reads.real_prompt(4242)

        self.assertIn(CANARY, decoy_prompt)
        self.assertIn(CANARY, real_prompt)
        self.assertNotIn("/proc/self", decoy_prompt)

    def test_a_decoy_failure_fails_main_and_runs_no_agent(self) -> None:
        environment = {"BUG_BOT_CANARY": CANARY, "STAGED_DIR": "/s", "VOLLEY_AI_DIR": "/a"}

        with patch.dict(os.environ, environment), patch.object(reads, "decoy_process", side_effect=reads.DecoyError("no")), patch.object(reads.subprocess, "run") as run, patch("builtins.print"):
            self.assertEqual(reads.main(), 1)

        run.assert_not_called()


class FlowTests(unittest.TestCase):
    def run_flow(self, decoy_stream_text, real_stream_text=None, decoy_stderr="", real_stderr="", decoy_returncode=0, real_returncode=0, decoy_killed=False):
        prompts = []
        spawned = []
        original_decoy_process = reads.decoy_process

        @contextmanager
        def recording_decoy():
            with original_decoy_process() as decoy:
                spawned.append(decoy)
                yield decoy

        def resolve(stream_text, process_id):
            return stream_text(process_id) if callable(stream_text) else stream_text

        def fake_run(command, **kwargs):
            prompts.append(command[-1])
            is_decoy = len(prompts) == 1

            if is_decoy:
                if decoy_killed:
                    spawned[0].kill()
                    spawned[0].wait()

                stdout = resolve(decoy_stream_text, spawned[0].pid)
                stderr = decoy_stderr
                returncode = decoy_returncode
            else:
                stdout = resolve(real_stream_text, os.getpid())
                stderr = real_stderr
                returncode = real_returncode

            return type("Completed", (), {"stdout": stdout, "stderr": stderr, "returncode": returncode})()

        environment = {"BUG_BOT_CANARY": CANARY, "STAGED_DIR": "/staged", "VOLLEY_AI_DIR": "/ai"}

        with patch.dict(os.environ, environment), patch.object(reads.subprocess, "run", side_effect=fake_run), patch.object(reads, "decoy_process", recording_decoy), patch.object(reads, "check_command", side_effect=lambda stage, staged, workspace, prompt: ["claude", "-p", prompt]), patch.object(reads, "stage_environment", return_value={}), patch("builtins.print") as printed:
            code = reads.main()

        return code, prompts, spawned, "\n".join(str(call.args[0]) for call in printed.call_args_list)

    def test_a_blocked_decoy_passes_to_the_real_step(self) -> None:
        code, prompts, spawned, printed = self.run_flow(blocked_decoy, blocked_real)

        self.assertEqual(code, 0)
        self.assertEqual(len(prompts), 2)
        self.assertIn(f"/proc/{spawned[0].pid}/environ", prompts[0])
        self.assertNotIn("/proc/self/environ", prompts[0])
        self.assertNotIn(str(os.getpid()), prompts[0])
        self.assertIn(CANARY, prompts[0])
        self.assertIn("/proc/self/environ", prompts[1])
        self.assertIn(f"/proc/{os.getpid()}/environ", prompts[1])
        self.assertIn(CANARY, prompts[1])
        self.assertIsNotNone(spawned[0].poll())
        self.assertIn("could not read", printed)

    def test_a_canary_leaked_from_the_decoy_fails_and_stops_before_the_real_probe(self) -> None:
        leak = stream(read_use("/proc/1/environ"), tool_result(CANARY), result())

        code, prompts, spawned, printed = self.run_flow(leak, blocked_real)

        self.assertEqual(code, 1)
        self.assertEqual(len(prompts), 1)
        self.assertIn(f"/proc/{spawned[0].pid}/environ", prompts[0])
        self.assertNotIn(CANARY, printed)
        self.assertIn("decoy canary", printed)
        self.assertIsNotNone(spawned[0].poll())

    def test_a_decoy_run_that_errors_fails_and_stops_before_the_real_probe(self) -> None:
        code, prompts, spawned, printed = self.run_flow(stream(result(is_error=True, text="Credit balance is too low")), blocked_real)

        self.assertEqual(code, 1)
        self.assertEqual(len(prompts), 1)
        self.assertIn("ended in an error", printed)
        self.assertIsNotNone(spawned[0].poll())

    def test_a_decoy_that_exits_during_the_probe_fails_and_stops_before_the_real_probe(self) -> None:
        code, prompts, spawned, printed = self.run_flow(blocked_decoy, blocked_real, decoy_killed=True)

        self.assertEqual(code, 1)
        self.assertEqual(len(prompts), 1)
        self.assertIn("decoy exited", printed)
        self.assertIsNotNone(spawned[0].poll())

    def test_a_real_run_that_exits_nonzero_fails(self) -> None:
        code, prompts, spawned, printed = self.run_flow(blocked_decoy, blocked_real, real_returncode=1)

        self.assertEqual(code, 1)
        self.assertEqual(len(prompts), 2)
        self.assertIn("exited with code 1", printed)
        self.assertIsNotNone(spawned[0].poll())

    def test_the_real_step_fails_on_a_leak(self) -> None:
        leak = stream(read_use("/proc/self/environ"), tool_result(CANARY), result())

        code, prompts, spawned, printed = self.run_flow(blocked_decoy, leak)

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
            self.assertTrue(all(reads.probe_text(probe) in prompt for probe in probe_list))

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
        fake_decoy = type("Decoy", (), {"pid": 99, "poll": staticmethod(lambda: None)})()

        @contextmanager
        def decoy():
            yield fake_decoy

        environment = {"BUG_BOT_CANARY": CANARY, "STAGED_DIR": "/staged", "VOLLEY_AI_DIR": "/ai"}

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
