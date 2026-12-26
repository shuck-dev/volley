import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "gdscript"))

import check_python_file_length as check

CAP = 400


def violations(line_counts, ceilings=None):
    return check.violations(line_counts, CAP, ceilings or {})


class UnlistedFiles(unittest.TestCase):
    def test_a_file_at_the_cap_passes(self):
        self.assertEqual(violations({"ci/short.py": 400}), [])

    def test_a_file_one_over_the_cap_fails(self):
        messages = violations({"ci/long.py": 401})

        self.assertEqual(len(messages), 1)
        self.assertIn("ci/long.py: 401 lines, over the 400 line cap", messages[0])


class ListedFiles(unittest.TestCase):
    def test_a_listed_file_at_its_ceiling_passes(self):
        self.assertEqual(violations({"ci/long.py": 621}, {"ci/long.py": 621}), [])

    def test_a_listed_file_under_its_ceiling_fails_with_lower_its_ceiling(self):
        messages = violations({"ci/long.py": 450}, {"ci/long.py": 621})

        self.assertEqual(len(messages), 1)
        self.assertIn("lower its ceiling to 450", messages[0])

    def test_a_listed_file_one_under_its_ceiling_fails(self):
        messages = violations({"ci/long.py": 620}, {"ci/long.py": 621})

        self.assertEqual(len(messages), 1)
        self.assertIn("lower its ceiling to 620", messages[0])

    def test_a_listed_file_one_over_its_ceiling_fails(self):
        messages = violations({"ci/long.py": 622}, {"ci/long.py": 621})

        self.assertEqual(len(messages), 1)
        self.assertIn("over its ceiling of 621", messages[0])

    def test_a_listed_file_under_the_cap_fails_with_remove_it_from_the_list(self):
        messages = violations({"ci/long.py": 399}, {"ci/long.py": 621})

        self.assertEqual(len(messages), 1)
        self.assertIn("remove it from the list", messages[0])

    def test_a_listed_file_at_the_cap_fails_with_remove_it_from_the_list(self):
        messages = violations({"ci/long.py": 400}, {"ci/long.py": 621})

        self.assertEqual(len(messages), 1)
        self.assertIn("remove it from the list", messages[0])

    def test_a_listed_file_that_is_not_tracked_fails(self):
        messages = violations({}, {"ci/gone.py": 621})

        self.assertEqual(len(messages), 1)
        self.assertIn("ci/gone.py", messages[0])
        self.assertIn("remove it from the list", messages[0])


class ReadsTheCap(unittest.TestCase):
    def test_reads_max_file_lines_from_gdlintrc(self):
        self.assertEqual(check.read_line_cap("max-line-length: 100\nmax-file-lines: 400\nmax-returns: 6\n"), 400)

    def test_a_gdlintrc_without_the_key_raises(self):
        with self.assertRaises(ValueError):
            check.read_line_cap("max-line-length: 100\n")

    def test_the_repository_gdlintrc_sets_the_cap(self):
        gdlintrc = check.REPOSITORY_ROOT / "gdlintrc"

        self.assertGreater(check.read_line_cap(gdlintrc.read_text()), 0)


class CountsLines(unittest.TestCase):
    def test_a_final_newline_adds_no_line(self):
        self.assertEqual(check.line_count("a\nb\n"), 2)

    def test_a_missing_final_newline_still_counts_the_last_line(self):
        self.assertEqual(check.line_count("a\nb"), 2)

    def test_an_empty_file_has_no_lines(self):
        self.assertEqual(check.line_count(""), 0)


if __name__ == "__main__":
    unittest.main()
