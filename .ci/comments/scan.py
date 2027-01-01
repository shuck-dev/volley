"""Find the comment lines of a source file, whatever its language."""

import io
import re
import tokenize

CODE_SPAN = re.compile(r"`[^`]*`")
NOT_PROSE = re.compile(r"^\s*([-*+]\s|\d+[.)]\s|@|[^\w\s]*$|[-=#_*~]{3})")
DIRECTIVE = re.compile(
    r"^\s*((shellcheck|noqa|yamllint|nosec|pragma|gdlint|gdformat)\b"
    r"|(type|pylint|mypy|pyright|ruff|fmt):)"
)
COMMENTED_CODE = re.compile(r"^ {2,}\S")
DOC_LINE = re.compile(r"^\s*##")
HEREDOC_START = re.compile(r"(?<!<)<<-?\s*[\"']?(\w+)[\"']?")
SHADER_SUFFIXES = (".gdshader", ".gdshaderinc")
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

        toggled = [
            quote
            for quote in TRIPLE_QUOTES
            if line.count(quote) % 2 == 1 and open_triple_quote in (None, quote)
        ]

        if path.endswith(".py") and toggled:
            open_triple_quote = None if open_triple_quote else toggled[0]
            candidates.append(None)
            continue

        if open_triple_quote:
            candidates.append(None)
            continue

        started = HEREDOC_START.search(line)

        is_shell_command = (
            started is not None
            and not line.lstrip().startswith("#")
            and not path.endswith((".gd", ".py", *SHADER_SUFFIXES))
        )

        if is_shell_command and any(
            later.strip() == started.group(1) for later in lines[index + 1 :]
        ):
            heredoc_end = started.group(1)

        candidates.append(
            pattern.match(line)
            if keep_exempt
            else comment_prose(line, pattern, skip_commented_code)
        )

    return candidates


def trailing_comments(lines, path):
    """Comments that follow code on their line, as (line index,
    text from the hash), in .gd and .py files."""

    if path.endswith(".gd"):
        return [
            (index, text)
            for index, text in gdscript_comments(lines)
            if not lines[index].lstrip().startswith("#")
        ]

    if not path.endswith(".py"):
        return []

    try:
        tokens = list(tokenize.generate_tokens(io.StringIO("\n".join(lines)).readline))
    except (tokenize.TokenError, SyntaxError):
        return []

    return [
        (token.start[0] - 1, token.string)
        for token in tokens
        if token.type == tokenize.COMMENT
        and lines[token.start[0] - 1][: token.start[1]].strip() != ""
    ]


def comment_start(line, open_quote):
    """The column where a comment begins, or None,
    and the triple quote still open at the line end."""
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
    """Every comment in a GDScript file, whole-line or trailing,
    as (line index, text from the hash)."""
    found = []
    open_quote = None

    for index, line in enumerate(lines):
        column, open_quote = comment_start(line, open_quote)

        if column is not None:
            found.append((index, line[column:].rstrip()))

    return found
