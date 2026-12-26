import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import check_folder_layout as check


class CountsFolderFiles(unittest.TestCase):
    def test_folder_count_takes_files_of_any_type_and_skips_sidecars(self):
        counts = check.folder_counts(
            [
                "scripts/effects/mote.gd",
                "scripts/effects/mote.gd.uid",
                "scripts/effects/mote.wav.import",
                "scripts/effects/mote.tscn",
                "scripts/effects/mote.tres",
                "scripts/effects/mote.gdshader",
                "scripts/effects/README.md",
            ]
        )

        self.assertEqual(counts, {"scripts/effects": 5})

    def test_subfolder_files_count_toward_subfolder(self):
        counts = check.folder_counts(["scripts/effects/mote.gd", "scripts/effects/motes/field.gd"])

        self.assertEqual(counts, {"scripts/effects": 1, "scripts/effects/motes": 1})

    def test_addon_files_do_not_count(self):
        counts = check.folder_counts(["addons/gut/gut.gd"])

        self.assertEqual(counts, {})

    def test_root_files_do_not_count(self):
        counts = check.folder_counts(["README.md", "./project.godot"])

        self.assertEqual(counts, {})

    def test_workflow_files_do_not_count(self):
        counts = check.folder_counts([".github/workflows/lint.yml", ".github/dependabot.yml"])

        self.assertEqual(counts, {".github": 1})

    def test_leading_dot_slash_is_ignored(self):
        counts = check.folder_counts(["./scripts/effects/mote.gd"])

        self.assertEqual(counts, {"scripts/effects": 1})


class SelectsChangedFolders(unittest.TestCase):
    def test_changed_folders_come_only_from_counted_files(self):
        folders = check.changed_folders(
            ["scripts/effects/mote.gd", "scripts/effects/mote.gd.uid", "docs/guide.md", "README.md"]
        )

        self.assertEqual(folders, {"scripts/effects", "docs"})


class RejectsOverLimitFolders(unittest.TestCase):
    def test_folder_with_ten_direct_files_passes(self):
        counts = check.folder_counts([f"scripts/many/file_{number}.gd" for number in range(10)])

        self.assertEqual(list(check.violations({"scripts/many"}, counts)), [])

    def test_folder_with_eleven_direct_files_fails(self):
        counts = check.folder_counts([f"scripts/many/file_{number}.gd" for number in range(11)])

        self.assertEqual(list(check.violations({"scripts/many"}, counts)), [("scripts/many", 11)])

    def test_sidecars_do_not_push_folder_over_limit(self):
        paths = [f"scripts/many/file_{number}.gd" for number in range(10)]
        counts = check.folder_counts(paths + [path + ".uid" for path in paths])

        self.assertEqual(list(check.violations({"scripts/many"}, counts)), [])

    def test_non_script_files_push_folder_over_limit(self):
        counts = check.folder_counts([f"docs/notes/note_{number}.md" for number in range(11)])

        self.assertEqual(list(check.violations({"docs/notes"}, counts)), [("docs/notes", 11)])

    def test_untouched_over_limit_folder_is_not_reported(self):
        counts = check.folder_counts([f"scripts/many/file_{number}.gd" for number in range(11)])

        self.assertEqual(list(check.violations(set(), counts)), [])

    def test_spikes_folder_passes_when_over_limit(self):
        paths = [f"docs/spikes/2026-01-{day}-idea.md" for day in range(10, 21)]
        folders = check.changed_folders(paths)

        self.assertEqual(list(check.violations(folders, check.folder_counts(paths))), [])
