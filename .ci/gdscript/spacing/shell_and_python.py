"""Find where a shell or Python script needs a blank line above a control keyword."""

import re

SHELL_KEYWORD = re.compile(r"^\s*(if|for|while|until|case|return|exit)\b(?!=)")
PYTHON_KEYWORD = re.compile(r"^\s*(if|for|while|return)\b")
SHELL_OPENER = re.compile(r"(\bthen|\bdo|\belse|\bin|\{|;;)$|^[^(]*\)$")
SHELL_CONTINUED = ("\\", "|", "&&", "||")
HEREDOC = re.compile(r"(?<!<)<<-?\s*[\"']?(\w+)[\"']?")
TRIPLE_QUOTES = ('"""', "'''")


def scan_script(lines, python):
    """Return a (code, inside_string) pair per line: code without comments,
    and whether the line starts in a string or bracket."""
    results = []
    quote = None
    depth = 0
    heredoc_end = None

    for line in lines:
        if heredoc_end is not None:
            results.append(("", True))
            heredoc_end = None if line.strip() == heredoc_end else heredoc_end
            continue

        inside = quote is not None or depth > 0
        code = []
        index = 0
        started = None
        arithmetic = 0

        while index < len(line):
            character = line[index]
            triple = line[index : index + 3]

            if quote is not None:
                if character == "\\" and (python or quote == '"'):
                    index += 2
                    continue

                if line.startswith(quote, index):
                    index += len(quote)
                    quote = None
                    continue

                index += 1
                continue

            if python and triple in TRIPLE_QUOTES:
                quote = triple
                index += 3
                continue

            if not python and line.startswith("((", index):
                arithmetic += 1
            elif not python and arithmetic and line.startswith("))", index):
                arithmetic -= 1
            elif not python and not arithmetic and character == "<" and started is None:
                started = HEREDOC.match(line, index)

            if character in "\"'":
                quote = character
            elif character == "\\" and not python:
                index += 1
            elif character == "#" and (python or index == 0 or line[index - 1] in " \t;"):
                break
            elif python and character in "([{":
                depth += 1
            elif python and character in ")]}":
                depth -= 1

            if quote is None:
                code.append(character)

            index += 1

        text = "".join(code).rstrip()

        if started is not None and quote is None:
            heredoc_end = started.group(1)

        results.append((text, inside))

    return results


def opens_script_block(code, python):
    stripped = code.strip()

    if python:
        return stripped.endswith(":")

    return bool(SHELL_OPENER.search(stripped))


def continues_script_statement(code, python):
    return not python and code.endswith(SHELL_CONTINUED)


def find_script_inserts(lines, python):
    keyword = PYTHON_KEYWORD if python else SHELL_KEYWORD
    scanned = scan_script(lines, python)
    inserts = set()
    previous_code = None
    comment_start = None

    for index, line in enumerate(lines):
        code, inside = scanned[index]

        if not line.strip():
            previous_code = None
            comment_start = None
            continue

        if inside:
            previous_code = code
            continue

        if line.lstrip().startswith("#"):
            if comment_start is None:
                comment_start = index

            continue

        starts_step = previous_code is not None and not opens_script_block(previous_code, python)

        if (
            starts_step
            and not continues_script_statement(previous_code, python)
            and keyword.match(code)
        ):
            inserts.add(index if comment_start is None else comment_start)

        previous_code = code
        comment_start = None

    return sorted(inserts)
