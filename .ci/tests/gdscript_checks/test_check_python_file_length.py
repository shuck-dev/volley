import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "gdscript"))

import check_python_file_length as check

CAP = 400


def violations(line_counts, ceilings=None):
    return check.violations(line_counts, CAP, ceilings or {})


class UnlistedFiles(unittest.TestCase):
    def test_file_at_cap_passes(self):
        self.assertEqual(violations({"ci/short.py": 400}), [])

    def test_file_one_line_over_cap_fails(self):
        messages = violations({"ci/long.py": 401})

        self.assertEqual(len(messages), 1)
        self.assertIn("ci/long.py: 401 lines, over the 400 line cap", messages[0])


class ListedFiles(unittest.TestCase):
    def test_listed_file_at_ceiling_passes(self):
        self.assertEqual(violations({"ci/long.py": 621}, {"ci/long.py": 621}), [])

    def test_listed_file_under_ceiling_fails_and_asks_for_lower_ceiling(self):
        messages = violations({"ci/long.py": 450}, {"ci/long.py": 621})

        self.assertEqual(len(messages), 1)
        self.assertIn("lower its ceiling to 450", messages[0])

    def test_listed_file_one_line_under_ceiling_fails(self):
        messages = violations({"ci/long.py": 620}, {"ci/long.py": 621})

        self.assertEqual(len(messages), 1)
        self.assertIn("lower its ceiling to 620", messages[0])

    def test_listed_file_one_line_over_ceiling_fails(self):
        messages = violations({"ci/long.py": 622}, {"ci/long.py": 621})

        self.assertEqual(len(messages), 1)
        self.assertIn("over its ceiling of 621", messages[0])

    def test_listed_file_under_cap_fails_and_asks_for_removal_from_list(self):
        messages = violations({"ci/long.py": 399}, {"ci/long.py": 621})

        self.assertEqual(len(messages), 1)
        self.assertIn("remove it from the list", messages[0])

    def test_listed_file_at_cap_fails_and_asks_for_removal_from_list(self):
        messages = violations({"ci/long.py": 400}, {"ci/long.py": 621})

        self.assertEqual(len(messages), 1)
        self.assertIn("remove it from the list", messages[0])

    def test_listed_file_that_is_not_tracked_fails(self):
        messages = violations({}, {"ci/gone.py": 621})

        self.assertEqual(len(messages), 1)
        self.assertIn("ci/gone.py", messages[0])
        self.assertIn("remove it from the list", messages[0])


class ReadsTheCap(unittest.TestCase):
    def test_line_cap_is_read_from_max_file_lines(self):
        self.assertEqual(check.read_line_cap("max-line-length: 100\nmax-file-lines: 400\nmax-returns: 6\n"), 400)

    def test_line_cap_raises_when_gdlintrc_lacks_key(self):
        with self.assertRaises(ValueError):
            check.read_line_cap("max-line-length: 100\n")

    def test_repository_gdlintrc_sets_line_cap(self):
        gdlintrc = check.REPOSITORY_ROOT / "gdlintrc"

        self.assertGreater(check.read_line_cap(gdlintrc.read_text()), 0)


class CountsLines(unittest.TestCase):
    def test_final_newline_adds_no_line(self):
        self.assertEqual(check.line_count("a\nb\n"), 2)

    def test_last_line_counts_when_final_newline_is_missing(self):
        self.assertEqual(check.line_count("a\nb"), 2)

    def test_empty_file_has_no_lines(self):
        self.assertEqual(check.line_count(""), 0)


if __name__ == "__main__":
    unittest.main()
