"""Check issue references, todo markers and Linear ids in comments."""

import re

from comments.scan import CODE_SPAN, comment_candidates

ISSUE_REFERENCE = r"(?:godot(?:-proposals)?#\d+|#\d{1,5})\b"
ISSUE_REFERENCE_TOKEN = re.compile(r"(?<![\w/&#])" + ISSUE_REFERENCE)
TRAILING_REFERENCES = re.compile(
    r",\s+" + ISSUE_REFERENCE + r"(?:\s+" + ISSUE_REFERENCE + r")*(?=[.!?][)\]}\"'`]*$)"
)
TODO_REFERENCE = re.compile(r"^\s*todo:\s+" + ISSUE_REFERENCE + r"(?=\s)", re.IGNORECASE)
TODO_MARKER = re.compile(r"^\s*todo:(?=\s|$)", re.IGNORECASE)
TODO_LOWERCASE = re.compile(r"^\s*todo:")
LINEAR_ID = re.compile(r"\bSH-\d+\b")


def misplaced_issue_reference(text):
    prose = CODE_SPAN.sub("", text).rstrip()
    prose = TODO_REFERENCE.sub("", prose, count=1)
    prose = TRAILING_REFERENCES.sub("", prose, count=1)

    return ISSUE_REFERENCE_TOKEN.search(prose) is not None


def find_misplaced_issue_references(lines, path):
    found = []

    for index, candidate in enumerate(comment_candidates(lines, path, skip_commented_code=True)):
        if candidate is not None and misplaced_issue_reference(candidate.group(3)):
            found.append(index)

    return found


def find_unnumbered_todos(lines, path):
    found = []

    for index, candidate in enumerate(comment_candidates(lines, path, skip_commented_code=True)):
        if candidate is None:
            continue

        text = candidate.group(3)

        if TODO_MARKER.match(text) and TODO_REFERENCE.match(text) is None:
            found.append(index)

    return found


def find_shouty_todos(lines, path):
    found = []

    for index, candidate in enumerate(comment_candidates(lines, path, skip_commented_code=True)):
        if candidate is None:
            continue

        text = candidate.group(3)

        if TODO_MARKER.match(text) and TODO_LOWERCASE.match(text) is None:
            found.append(index)

    return found


def find_linear_ids(lines, path):
    found = []

    for index, candidate in enumerate(comment_candidates(lines, path, skip_commented_code=True)):
        if candidate is not None and LINEAR_ID.search(candidate.group(3)):
            found.append(index)

    return found
