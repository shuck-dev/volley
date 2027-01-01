import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "assets" / "check_asset_size.py"
LIMIT_BYTES = 500 * 1024
LARGE = b"x" * (LIMIT_BYTES + 1)
POINTER = (
    b"version https://git-lfs.github.com/spec/v1\noid sha256:" + b"0" * 64 + b"\nsize 2000000\n"
)
MISSING_OBJECT = "1" * 40


class RepositoryCase(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.repository = Path(folder.name)

        # A commit hook exports GIT_DIR and its index, which would point these commands at the real repository.
        self.environment = {
            name: value for name, value in os.environ.items() if not name.startswith("GIT_")
        }
        self.environment.update(GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1")
        self.environment.update(GIT_AUTHOR_NAME="Test", GIT_AUTHOR_EMAIL="test@example.invalid")
        self.environment.update(
            GIT_COMMITTER_NAME="Test", GIT_COMMITTER_EMAIL="test@example.invalid"
        )

        self.git("init", "-q", "-b", "main")
        self.git("commit", "-q", "--allow-empty", "-m", "start")

    def git(self, *arguments):
        subprocess.run(["git", *arguments], cwd=self.repository, env=self.environment, check=True)

    def write(self, path, content):
        target = self.repository / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(content)

    def stage(self, path, content):
        self.write(path, content)
        self.git("add", "--", path)

    def commit(self, path, content):
        self.stage(path, content)
        self.git("commit", "-q", "-m", path)

    def check(self, *arguments):
        command = [sys.executable, str(SCRIPT), *arguments]

        return subprocess.run(
            command,
            check=False,
            cwd=self.repository,
            env=self.environment,
            capture_output=True,
            text=True,
            encoding="utf-8",
        )


class ChecksStagedFiles(RepositoryCase):
    def test_source_art_is_rejected_in_any_letter_case(self):
        paths = ["a.psd", "b.PSB", "c.Ase", "d.aseprite", "e.KRA", "f.clip", "g.ProCreate", "h.xcf"]

        for path in paths:
            self.stage(path, b"art")

        result = self.check()

        self.assertEqual(result.returncode, 1)
        self.assertIn('See "Source files" in docs/process/art/tech-pipeline.md.', result.stderr)

        for path in paths:
            self.assertIn(f"error: {path} is a source art file", result.stderr)

    def test_source_art_is_rejected_when_stored_as_lfs_pointer(self):
        self.stage("sam.psd", POINTER)

        result = self.check()

        self.assertEqual(result.returncode, 1)
        self.assertIn("error: sam.psd is a source art file", result.stderr)

    def test_lfs_pointer_passes(self):
        self.stage("sam.png", POINTER)

        result = self.check()

        self.assertEqual((result.returncode, result.stderr), (0, ""))

    def test_file_over_500_kb_is_rejected_when_first_line_is_lfs_pointer_line(self):
        self.stage("padded.bin", POINTER + LARGE)

        result = self.check()

        self.assertEqual(result.returncode, 1)
        self.assertIn("error: padded.bin is 500KB, exceeds 500KB limit", result.stderr)

    def test_file_passes_when_exactly_500_kb(self):
        self.stage("limit.bin", b"x" * LIMIT_BYTES)

        result = self.check()

        self.assertEqual((result.returncode, result.stderr), (0, ""))

    def test_file_is_rejected_when_1_byte_over_500_kb(self):
        self.stage("large.bin", LARGE)

        result = self.check()

        self.assertEqual(result.returncode, 1)
        self.assertIn("error: large.bin is 500KB, exceeds 500KB limit", result.stderr)
        self.assertIn("Run: git lfs track <pattern>", result.stderr)

    def test_file_is_rejected_when_name_has_non_ascii_space_and_newline(self):
        path = "café art\nfinal.PSD"
        self.stage(path, b"art")

        result = self.check()

        self.assertEqual(result.returncode, 1)
        self.assertIn(f"error: {path} is a source art file", result.stderr)

    def test_import_and_addon_files_pass(self):
        self.stage("large.import", LARGE)
        self.stage("addons/tool/large.bin", LARGE)
        self.stage("addons/tool/art.psd", b"art")

        result = self.check()

        self.assertEqual((result.returncode, result.stderr), (0, ""))

    def test_deleted_large_file_passes(self):
        self.commit("large.bin", LARGE)
        self.git("rm", "-q", "large.bin")

        result = self.check()

        self.assertEqual((result.returncode, result.stderr), (0, ""))

    def test_renamed_large_file_and_source_art_are_rejected_under_own_paths(self):
        self.commit("large.bin", LARGE)
        self.git("mv", "large.bin", "moved.bin")
        self.stage("sam.psd", b"art")

        result = self.check()

        self.assertEqual(result.returncode, 1)
        self.assertIn("error: moved.bin is 500KB, exceeds 500KB limit", result.stderr)
        self.assertIn("error: sam.psd is a source art file", result.stderr)

    def test_staged_large_file_is_rejected_when_shrunk_on_disk_only(self):
        self.stage("large.bin", LARGE)
        self.write("large.bin", b"small")

        result = self.check()

        self.assertEqual(result.returncode, 1)

    def test_submodule_passes(self):
        self.git("update-index", "--add", "--cacheinfo", f"160000,{MISSING_OBJECT},vendor/library")

        result = self.check()

        self.assertEqual((result.returncode, result.stderr), (0, ""))

    def test_file_is_rejected_when_size_cannot_be_read(self):
        self.git("update-index", "--add", "--cacheinfo", f"100644,{MISSING_OBJECT},lost.bin")

        result = self.check()

        self.assertEqual(result.returncode, 1)
        self.assertIn("error: cannot read the size of lost.bin", result.stderr)


class ChecksFilesSinceBase(RepositoryCase):
    def test_committed_large_file_is_rejected(self):
        self.git("switch", "-q", "-c", "topic")
        self.commit("large.bin", LARGE)

        result = self.check("--diff", "main")

        self.assertEqual(result.returncode, 1)
        self.assertIn("error: large.bin is 500KB", result.stderr)

    def test_large_file_passes_when_changed_on_base_only(self):
        self.commit("large.bin", LARGE)
        self.git("switch", "-q", "-c", "topic")
        self.git("switch", "-q", "main")
        self.commit("large.bin", b"small")
        self.git("switch", "-q", "topic")

        result = self.check("--diff", "main")

        self.assertEqual((result.returncode, result.stderr), (0, ""))

    def test_check_fails_when_git_diff_fails(self):
        result = self.check("--diff", "no-such-ref")

        self.assertNotEqual(result.returncode, 0)
        self.assertIn("no-such-ref", result.stderr)

    def test_check_fails_when_base_is_empty(self):
        self.commit("large.bin", LARGE)

        result = self.check("--diff", "")

        self.assertNotEqual(result.returncode, 0)
        self.assertIn("--diff requires a base ref", result.stderr)


if __name__ == "__main__":
    unittest.main()
