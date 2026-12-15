import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import check_comments


def misplaced(comment):
    return check_comments.misplaced_issue_reference(comment)


def is_trailing_reference(comment):
    return check_comments.TRAILING_REFERENCES.search(comment) is not None


class RecognisesIssueReferences(unittest.TestCase):
    def test_trailing_reference_passes_for_each_citation_shape(self):
        for reference in ["godot-proposals#12224", "godot#64890", "#1363"]:
            with self.subTest(reference=reference):
                comment = f"The engine drops the signal, {reference}."

                self.assertFalse(misplaced(comment))
                self.assertTrue(is_trailing_reference(comment))

    def test_proposal_reference_is_one_token(self):
        token = check_comments.ISSUE_REFERENCE_TOKEN.search("See godot-proposals#12224 here.")

        self.assertEqual(token.group(0), "godot-proposals#12224")

    def test_bare_proposals_name_is_not_a_reference(self):
        self.assertIsNone(check_comments.ISSUE_REFERENCE_TOKEN.search("See godot-proposals for the idea."))
        self.assertIsNone(check_comments.ISSUE_REFERENCE_TOKEN.search("See godot-proposals# for the idea."))

    def test_reference_mid_sentence_is_misplaced(self):
        self.assertTrue(misplaced("The engine drops godot-proposals#12224 on reload."))


if __name__ == "__main__":
    unittest.main()
