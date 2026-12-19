#!/usr/bin/env python3
"""Check comment prose in .gd, .py, .sh, .yml and shader files, covering sentence structure, issue references, semicolons, colons, and the two-line cap on a comment block.
Every prose comment line ends a sentence, and an issue reference sits last before the final full stop or right after `todo:`, which always carries one.
A GDScript file carries no section divider, and a test file carries no header comment detached from the line below it.
"""

import io
import re
import sys
import tokenize

SENTENCE_END = re.compile(r"[.!?][)\]}\"'`]*$")
NOT_PROSE = re.compile(r"^\s*([-*+]\s|\d+[.)]\s|@|[^\w\s]*$|[-=#_*~]{3})")
DIRECTIVE = re.compile(r"^\s*((shellcheck|noqa|yamllint|nosec|pragma|gdlint|gdformat)\b|(type|pylint|mypy|pyright|ruff|fmt):)")
COMMENTED_CODE = re.compile(r"^ {2,}\S")
REGION_MARKER = re.compile(r"^(end)?region\b")
BLOCK_EXEMPT = re.compile(r"^\s*([^\w\s]*$|[-=#_*~]{3})")
CODE_SPAN = re.compile(r"`[^`]*`")
SENTENCE_BREAK = re.compile(r"(?<!\be\.g)(?<!\bi\.e)(?<!\bvs)(?<!\betc)[.!?]\s+(?=[A-Z(\"'])")
ISSUE_REFERENCE = r"(?:godot(?:-proposals)?#\d+|#\d{1,5})\b"
ISSUE_REFERENCE_TOKEN = re.compile(r"(?<![\w/&#])" + ISSUE_REFERENCE)
TRAILING_REFERENCES = re.compile(r",\s+" + ISSUE_REFERENCE + r"(?:\s+" + ISSUE_REFERENCE + r")*(?=[.!?][)\]}\"'`]*$)")
TODO_REFERENCE = re.compile(r"^\s*todo:\s+" + ISSUE_REFERENCE + r"(?=\s)", re.IGNORECASE)
TODO_MARKER = re.compile(r"^\s*todo:(?=\s|$)", re.IGNORECASE)
TODO_LOWERCASE = re.compile(r"^\s*todo:")
LINEAR_ID = re.compile(r"\bSH-\d+\b")
URL = re.compile(r"\w+://\S*")
BBCODE_SPAN = re.compile(r"\[code\].*?\[/code\]")
BBCODE_TAG = re.compile(r"\[[^\]]*\]")
SNAKE_CASE_NAME = re.compile(r"(?<!\w)_?[A-Za-z0-9]+(?:_[A-Za-z0-9]+)+(?![\w])")
CODE_FILE_NAME = re.compile(r"(?<![\w.])[\w/-]*\w\.(?:gd|tscn|tres|gdshaderinc|gdshader|png|svg|json|cfg)\b")
DOC_TAG = re.compile(r"^\s@(?:tutorial(?:\([^)]*\))?|deprecated|experimental):?\s*")
DIGIT_COLON = re.compile(r"\d+(:\d+)+")
LONG_LINE = 100
VAR_DECLARATION = re.compile(r"^\s*(@\w+(\([^)]*\))?\s+)*(static\s+)?var\s")
DOC_LINE = re.compile(r"^\s*##")
CLASS_HEADER = re.compile(r"^\s*(extends|class_name)\b")
CLASS_ANNOTATION = re.compile(r"^\s*@(tool|icon|abstract|static_unload)\b")
SECTION_DIVIDER = re.compile(r"^#+\s*[-=_*~#]{3,}")
TEST_FILE = re.compile(r"(^|/)tests/(.*/)?test_[^/]*\.gd$")
TEST_COMMENT_ALLOWED = re.compile(r"^#+\s*(todo:|gdlint:|gdformat:)", re.IGNORECASE)
HEREDOC_START = re.compile(r"(?<!<)<<-?\s*[\"']?(\w+)[\"']?")
SHADER_SUFFIXES = (".gdshader", ".gdshaderinc")
MAX_BLOCK_LINES = 2
TRIPLE_QUOTES = ('"""', "'''")


def comment_pattern(path):
    if path.endswith(".gd"):
        return re.compile(r"^(\s*)(##|#)(.*)$")

    if path.endswith(SHADER_SUFFIXES):
        return re.compile(r"^(\s*)(//)(.*)$")

    return re.compile(r"^(\s*)(#)(.*)$")


def comment_prose(line, pattern, skip_commented_code):
    match = pattern.match(line)

    if match is None or not match.group(3).startswith(" "):
        return None

    if NOT_PROSE.match(match.group(3)) or DIRECTIVE.match(match.group(3)):
        return None

    if skip_commented_code and COMMENTED_CODE.match(match.group(3)):
        return None

    return match


def comment_candidates(lines, path, skip_commented_code=False, keep_exempt=False):
    pattern = comment_pattern(path)
    candidates = []
    open_triple_quote = None
    heredoc_end = None

    for index, line in enumerate(lines):
        if heredoc_end is not None:
            if line.strip() == heredoc_end:
                heredoc_end = None

            candidates.append(None)
            continue

        toggled = [quote for quote in TRIPLE_QUOTES if line.count(quote) % 2 == 1 and open_triple_quote in (None, quote)]

        if path.endswith(".py") and toggled:
            open_triple_quote = None if open_triple_quote else toggled[0]
            candidates.append(None)
            continue

        if open_triple_quote:
            candidates.append(None)
            continue

        started = HEREDOC_START.search(line)

        is_shell_command = started is not None and not line.lstrip().startswith("#") and not path.endswith((".gd", ".py", *SHADER_SUFFIXES))

        if is_shell_command and any(later.strip() == started.group(1) for later in lines[index + 1 :]):
            heredoc_end = started.group(1)

        candidates.append(pattern.match(line) if keep_exempt else comment_prose(line, pattern, skip_commented_code))

    return candidates


def find_split_sentences(lines, path):
    candidates = comment_candidates(lines, path)
    found = []

    for index in range(len(lines) - 1):
        first = candidates[index]
        second = candidates[index + 1]

        if first is None or second is None:
            continue

        if first.group(1) != second.group(1) or first.group(2) != second.group(2):
            continue

        if not SENTENCE_END.search(first.group(3).rstrip()):
            found.append(index)

    return found


def find_unended_comments(lines, path):
    candidates = comment_candidates(lines, path, skip_commented_code=True)
    found = []

    for index, candidate in enumerate(candidates):
        if candidate is None or SENTENCE_END.search(candidate.group(3).rstrip()):
            continue

        following = candidates[index + 1] if index + 1 < len(candidates) else None

        if following is not None and following.group(1) == candidate.group(1) and following.group(2) == candidate.group(2):
            continue

        found.append(index)

    return found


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


def find_semicolons(lines, path):
    found = []

    for index, candidate in enumerate(comment_candidates(lines, path)):
        if candidate is not None and ";" in CODE_SPAN.sub("", candidate.group(3)):
            found.append(index)

    return found


def has_prose_colon(comment):
    """Whether a comment match holds a colon outside a code span, BBCode span, URL, digits and todo marker."""
    prose = TODO_MARKER.sub("", CODE_SPAN.sub("", comment.group(3)), count=1)

    if comment.group(2) == "##":
        prose = BBCODE_SPAN.sub("", prose)

    return ":" in DIGIT_COLON.sub("", URL.sub("", prose))


def trailing_comments(lines, path):
    """Comments that follow code on their line, as (line index, text from the hash), in .gd and .py files."""

    if path.endswith(".gd"):
        return [(index, text) for index, text in gdscript_comments(lines) if not lines[index].lstrip().startswith("#")]

    if not path.endswith(".py"):
        return []

    try:
        tokens = list(tokenize.generate_tokens(io.StringIO("\n".join(lines)).readline))
    except (tokenize.TokenError, SyntaxError):
        return []

    return [
        (token.start[0] - 1, token.string)
        for token in tokens
        if token.type == tokenize.COMMENT and lines[token.start[0] - 1][: token.start[1]].strip() != ""
    ]


def find_colons(lines, path):
    found = []
    pattern = comment_pattern(path)

    for index, candidate in enumerate(comment_candidates(lines, path, skip_commented_code=True)):
        if candidate is not None and has_prose_colon(candidate):
            found.append(index)

    for index, text in trailing_comments(lines, path):
        comment = comment_prose(text, pattern, True)

        if comment is not None and has_prose_colon(comment) and index not in found:
            found.append(index)

    return sorted(found)


def find_long_multi_sentence(lines, path):
    found = []

    for index, candidate in enumerate(comment_candidates(lines, path)):
        if candidate is None or len(lines[index].rstrip()) <= LONG_LINE:
            continue

        if SENTENCE_BREAK.search(CODE_SPAN.sub("Code", candidate.group(3))):
            found.append(index)

    return found


def find_multi_sentence_docstrings(lines, path):
    found = []

    if not path.endswith(".gd"):
        return found

    for index, candidate in enumerate(comment_candidates(lines, path)):
        if candidate is None or candidate.group(2) != "##":
            continue

        if SENTENCE_BREAK.search(CODE_SPAN.sub("Code", candidate.group(3))):
            found.append(index)

    return found


def unmarked_name_problem(text):
    """What a docstring line's text leaves unmarked, as a short message, or None when every code name sits in BBCode."""

    if "`" in text:
        return "docstring is BBCode, drop the backticks and wrap the name in [code] or a cross-reference tag"

    prose = BBCODE_TAG.sub("", BBCODE_SPAN.sub("", URL.sub("", text)))

    if CODE_FILE_NAME.search(prose):
        return "docstring names a file bare, wrap it in [code]"

    if SNAKE_CASE_NAME.search(prose):
        return "docstring names a code identifier bare, wrap it in [code] or a cross-reference tag such as [member x] or [method x]"

    return None


def docstring_prose(line, pattern):
    """A docstring line's prose after any leading doc tag, or None when it is not a docstring line."""
    match = pattern.match(line)

    if match is None or match.group(2) != "##" or not match.group(3).startswith(" "):
        return None

    text = match.group(3)
    tag = DOC_TAG.match(text)

    if tag is not None:
        return text[tag.end() :]

    if NOT_PROSE.match(text) or DIRECTIVE.match(text):
        return None

    return text


def find_unmarked_docstring_names(lines, path):
    """Docstring lines in a .gd file as (line index, message) where a code name sits outside BBCode."""
    found = []

    if not path.endswith(".gd"):
        return found

    pattern = comment_pattern(path)

    for index, line in enumerate(lines):
        text = docstring_prose(line, pattern)

        if text is None:
            continue

        problem = unmarked_name_problem(text)

        if problem is not None:
            found.append((index, problem))

    return found


def find_multiline_var_docs(lines, path):
    found = []

    if not path.endswith(".gd"):
        return found

    for index, line in enumerate(lines):
        if not VAR_DECLARATION.match(line):
            continue

        if index >= 2 and DOC_LINE.match(lines[index - 1]) and DOC_LINE.match(lines[index - 2]):
            found.append(index)

    return found


def comment_start(line, open_quote):
    """The column where a comment begins, or None, and the triple quote still open at the line end."""
    index = 0
    quote = open_quote

    while index < len(line):
        if quote is not None and line[index] == "\\":
            index += 2
        elif quote is not None and line.startswith(quote, index):
            index += len(quote)
            quote = None
        elif quote is not None:
            index += 1
        elif line[index] == "#":
            return index, None
        elif line[index] in "\"'":
            quote = line[index] * 3 if line.startswith(line[index] * 3, index) else line[index]
            index += len(quote)
        else:
            index += 1

    return None, quote if quote is not None and len(quote) == 3 else None


def gdscript_comments(lines):
    """Every comment in a GDScript file, whole-line or trailing, as (line index, text from the hash)."""
    found = []
    open_quote = None

    for index, line in enumerate(lines):
        column, open_quote = comment_start(line, open_quote)

        if column is not None:
            found.append((index, line[column:].rstrip()))

    return found


def find_section_dividers(lines, path):
    if not path.endswith(".gd"):
        return []

    return [index for index, text in gdscript_comments(lines) if SECTION_DIVIDER.match(text)]


def comment_block_end(lines, start):
    index = start

    while index < len(lines) and lines[index].lstrip().startswith("#"):
        index += 1

    return index


def find_test_headers(lines, path):
    """The first line of each comment block in a test file's header area: any block ahead of the first extends or class_name, and later a block a blank line cuts off from what follows."""

    if TEST_FILE.search(path) is None:
        return []

    found = []
    index = 0
    seen_class_header = False

    while index < len(lines):
        line = lines[index]

        if CLASS_HEADER.match(line):
            seen_class_header = True
            index += 1
        elif line.strip() == "" or CLASS_ANNOTATION.match(line):
            index += 1
        elif line.lstrip().startswith("#"):
            end = comment_block_end(lines, index)
            detached = end >= len(lines) or lines[end].strip() == ""
            pragma_only = all(TEST_COMMENT_ALLOWED.match(block_line.lstrip()) for block_line in lines[index:end])

            if (detached or not seen_class_header) and not pragma_only:
                found.append(index)

            index = end
        else:
            break

    return found


def find_long_file_headers(lines, path):
    found = []

    if not path.endswith(".gd"):
        return found

    index = 0
    seen_class_header = False

    while index < len(lines):
        if lines[index].strip() == "":
            index += 1
            continue

        if CLASS_HEADER.match(lines[index]):
            seen_class_header = True
            index += 1
            continue

        if CLASS_ANNOTATION.match(lines[index]):
            index += 1
            continue

        break

    if index >= len(lines) or not DOC_LINE.match(lines[index]):
        return found

    start = index

    while index < len(lines) and DOC_LINE.match(lines[index]):
        index += 1

    count = index - start
    followed_by_blank = index >= len(lines) or lines[index].strip() == ""

    if seen_class_header and not followed_by_blank:
        return found

    if count <= 2:
        return found

    found.append((start, count))

    return found


def counts_toward_block(match):
    """Whether a comment line is text, so it counts toward the block cap. Bullets, numbered lines and `#a` lines count."""
    text = match.group(3)

    if text.startswith("!") or DIRECTIVE.match(text) or REGION_MARKER.match(text) or COMMENTED_CODE.match(text):
        return False

    return BLOCK_EXEMPT.match(text) is None


def find_long_comment_blocks(lines, path):
    """Comment blocks as (first line index, text line count) where a run of whole-line comments passes MAX_BLOCK_LINES.
    A run shares one indent and one marker, so `##` and `#` lines make separate blocks.
    A shebang, directive, region marker, commented-out code, divider or bare `#` line sits in the run but is not counted, and a blank, code, heredoc or docstring line ends it.
    """
    matches = comment_candidates(lines, path, keep_exempt=True)
    found = []
    index = 0

    while index < len(matches):
        if matches[index] is None:
            index += 1
            continue

        start = index
        count = 0
        kind = matches[index].group(1, 2)

        while index < len(matches) and matches[index] is not None and matches[index].group(1, 2) == kind:
            if counts_toward_block(matches[index]):
                count += 1

            index += 1

        if count > MAX_BLOCK_LINES:
            found.append((start, count))

    return found


def main(arguments):
    failed = False

    for path in arguments:
        with open(path) as handle:
            lines = handle.read().split("\n")

        for index in find_split_sentences(lines, path):
            failed = True
            print(f"{path}:{index + 1}: comment line ends mid-sentence, keep whole sentences per line: {lines[index].strip()}")

        for index in find_unended_comments(lines, path):
            failed = True
            print(f"{path}:{index + 1}: comment line does not end with a full stop, end the sentence: {lines[index].strip()}")

        for index in find_misplaced_issue_references(lines, path):
            failed = True
            print(f"{path}:{index + 1}: issue reference goes last before the full stop, after a comma, or right after todo: {lines[index].strip()}")

        for index in find_unnumbered_todos(lines, path):
            failed = True
            print(f"{path}:{index + 1}: todo carries an issue number, write todo: #N and what is left: {lines[index].strip()}")

        for index in find_shouty_todos(lines, path):
            failed = True
            print(f"{path}:{index + 1}: todo is lowercase, write todo: #N and what is left: {lines[index].strip()}")

        for index in find_linear_ids(lines, path):
            failed = True
            print(f"{path}:{index + 1}: comment names a Linear id, cite the GitHub issue as #N instead: {lines[index].strip()}")

        for index in find_semicolons(lines, path):
            failed = True
            print(f"{path}:{index + 1}: comment uses a semicolon, split it into sentences: {lines[index].strip()}")

        for index in find_colons(lines, path):
            failed = True
            print(f"{path}:{index + 1}: comment uses a colon, say it as a plain sentence: {lines[index].strip()}")

        for index in find_long_multi_sentence(lines, path):
            failed = True
            print(f"{path}:{index + 1}: long comment holds several sentences, give each its own line: {lines[index].strip()}")

        for index in find_multiline_var_docs(lines, path):
            failed = True
            print(f"{path}:{index + 1}: a variable's docstring is one line: {lines[index].strip()}")

        for index in find_multi_sentence_docstrings(lines, path):
            failed = True
            print(f"{path}:{index + 1}: a docstring holds one sentence: {lines[index].strip()}")

        for index, problem in find_unmarked_docstring_names(lines, path):
            failed = True
            print(f"{path}:{index + 1}: {problem}: {lines[index].strip()}")

        for index in find_section_dividers(lines, path):
            failed = True
            print(f"{path}:{index + 1}: section divider, let the names do the grouping: {lines[index].strip()}")

        for index in find_test_headers(lines, path):
            failed = True
            print(f"{path}:{index + 1}: test header comment, attach a why to the line it explains or drop it: {lines[index].strip()}")

        header_starts = set()

        for start, count in find_long_file_headers(lines, path):
            failed = True
            header_starts.add(start)
            print(f"{path}:{start + 1}: file header runs to {count} lines, keep it to two")

        for start, count in find_long_comment_blocks(lines, path):
            if start not in header_starts:
                failed = True
                print(f"{path}:{start + 1}: comment block runs to {count} lines, keep it to two")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
