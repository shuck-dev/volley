#!/usr/bin/env python3
"""Check or fix the blank-line rules in GDScript function bodies, above documented and commented members, around assert blocks, after var-built steps, around tree entry, around declarations whose value spans several lines, and after the file doc.
Shell and Python files get the shorter rule: a blank line above a control keyword that follows another statement in its block.
"""

import re
import sys

SPACED = re.compile(r"^\s+(if|for|while|match|return|await)\b")
SPREAD_DECLARATION = re.compile(r"^(?:(?:@\w+(?:\([^)]*\))?|static)\s+)*(const|var|enum)\b")
LOCAL_SPREAD_DECLARATION = re.compile(
    r"^\s+(?:(?:@\w+(?:\([^)]*\))?|static)\s+)*(const|var|enum)\b"
)
TOP_ANNOTATION = re.compile(r"^@\w+(\(.*\))?\s*$")
EMIT = re.compile(r"^\s+[\w.\[\]]*\.emit\(")
ASSERT = re.compile(r"^\s+assert\w*\(")
CONTINUATION = re.compile(r"^\s+(elif\b|else\s*:)")
FUNCTION = re.compile(r"^\s*(static\s+)?func\s")
GROUP = re.compile(r"^@export_(group|subgroup|category)\b")
CLASS_HEADER = re.compile(r"^\s*(extends|class_name)\b")
REGION = re.compile(r"^#(end)?region\b")
CLASS_ANNOTATION = re.compile(r"^\s*@(tool|icon|abstract|static_unload)\b")
MEMBER = re.compile(
    r"^\s*(signal|enum|const|var|func|class|static|@export\w*|@rpc\w*|@warning_ignore\w*|@onready)\b"
)
TREE_ENTRY = re.compile(r"^\s+(?:[\w.\[\]()]*\.)?(add_child|add_sibling|reparent)\(")
VAR_LINE = re.compile(r"^\s+var\s")
ANNOTATION = re.compile(r"^\s+@\w+(\(.*\))?\s*$")
CONTINUED = (",", "(", "[", "{", "\\")
VAR_DECLARATION = re.compile(r"^(\t+)var\s+(\w+)")
FIRST_NAME = re.compile(r"^\t*(\w+)")
STEP_EXEMPT = re.compile(r"^\s+(#|elif\b|else\s*:|if\b|for\b|while\b|match\b|return\b|await\b)")
STRINGS = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'')


def indent_of(line):
    return len(re.match(r"\t*", line).group())


def bracket_delta(line):
    code = STRINGS.sub("", line).split("#", 1)[0]
    delta = 0

    for character in code:
        if character in "([{":
            delta += 1
        elif character in ")]}":
            delta -= 1

    return delta


def needs_blank(line, previous, head=None):
    if previous is None or previous.rstrip().endswith(":"):
        return False

    if CONTINUATION.match(line):
        return False

    if ASSERT.match(line):
        return not ASSERT.match(head or previous)

    if EMIT.match(line):
        return not EMIT.match(previous)

    if EMIT.match(previous):
        return True

    if ASSERT.match(head or previous):
        return True

    if TREE_ENTRY.match(line):
        return not TREE_ENTRY.match(head or previous)

    if TREE_ENTRY.match(head or previous):
        return True

    if SPACED.match(line):
        return True

    return indent_of(previous) > indent_of(line)


def declares(lines, index):
    if VAR_LINE.match(lines[index]):
        return True

    if not ANNOTATION.match(lines[index]) or index + 1 >= len(lines):
        return False

    return bool(VAR_LINE.match(lines[index + 1]) or ANNOTATION.match(lines[index + 1]))


def needs_blank_above_var(line_declares, previous, head_declares, line):
    if previous is None or not line_declares or head_declares:
        return False

    code = STRINGS.sub("", previous).split("#", 1)[0].strip()

    if not code or code.endswith(CONTINUED):
        return False

    return indent_of(previous) == indent_of(line) and not opens_block(previous)


def needs_blank_above_doc(line, previous):
    if not line.startswith("##") or previous is None:
        return False

    previous = previous.strip()

    if not previous or previous.startswith("#"):
        return False

    return not GROUP.match(previous)


def comments_a_member(lines, index):
    line = lines[index]

    if not line.startswith("#") or line.startswith("##") or REGION.match(line) or index == 0:
        return False

    previous = lines[index - 1].strip()

    if not previous or previous.startswith("#") or GROUP.match(previous):
        return False

    while index < len(lines) and lines[index].startswith("#"):
        index += 1

    return index < len(lines) and bool(MEMBER.match(lines[index]) and lines[index][0] != "\t")


def opens_block(line):
    return STRINGS.sub("", line).split("#", 1)[0].rstrip().endswith(":")


def needs_blank_above_comment(line, previous):
    if previous is None or opens_block(previous):
        return False

    return indent_of(previous) >= indent_of(line)


def run_length(lines, depths, start, indent):
    count = 0

    for index in range(start, len(lines)):
        line = lines[index]

        if not line.strip() or indent_of(line) < indent:
            break

        starts_statement = depths[index] == 0 and not line.strip().startswith("#")

        if indent_of(line) == indent and starts_statement:
            count += 1

    return count


def acts_on(line, names, indent):
    first = FIRST_NAME.match(line)

    return indent_of(line) == indent and first is not None and first.group(1) in names


def find_build_use_inserts(lines):
    inserts = set()
    depths = []
    depth = 0

    for line in lines:
        depths.append(depth)
        depth += bracket_delta(line)

    index = 0

    while index < len(lines):
        opening = VAR_DECLARATION.match(lines[index])

        if not opening or depths[index] > 0:
            index += 1
            continue

        indent = len(opening.group(1))
        names = set()
        step_lines = 0
        previous_was_var = True
        end = index

        while end < len(lines):
            line = lines[end]
            declaration = VAR_DECLARATION.match(line)

            if depths[end] > 0 or indent_of(line) > indent:
                end += 1
                continue

            if TREE_ENTRY.match(line) and indent_of(line) == indent:
                break

            if ANNOTATION.match(line) and indent_of(line) == indent and declares(lines, end):
                step_lines += 1
                end += 1
                continue

            if declaration and indent_of(line) == indent:
                if not previous_was_var and step_lines:
                    break

                names.add(declaration.group(2))
            elif not acts_on(line, names, indent):
                break

            previous_was_var = bool(declaration)
            step_lines += 1
            end += 1

        index = max(end, index + 1)

        if end >= len(lines) or step_lines < 2:
            continue

        following = lines[end]

        if indent_of(following) != indent or STEP_EXEMPT.match(following) or not following.strip():
            continue

        if run_length(lines, depths, end, indent) >= 2:
            inserts.add(end)

    return inserts


def find_file_doc_wedges(lines):
    index = 0

    while index < len(lines):
        if lines[index].strip() == "":
            index += 1
            continue

        if CLASS_HEADER.match(lines[index]) or CLASS_ANNOTATION.match(lines[index]):
            index += 1
            continue

        break

    if index >= len(lines) or not lines[index].startswith("##"):
        return []

    while index < len(lines) and lines[index].startswith("##"):
        index += 1

    if index >= len(lines) or lines[index].strip() == "":
        return []

    if MEMBER.match(lines[index]):
        return []

    return [index]


def bunches(line):
    return bool(line.strip()) and not line.startswith("#")


def attached_local_line(line, indent):
    if indent_of(line) != indent:
        return False

    stripped = line.strip()

    return stripped.startswith("#") or bool(ANNOTATION.match(line))


def find_spread_declaration_inserts(lines):
    """Return indexes needing a blank line around a declaration whose value runs over several lines."""
    inserts = []
    depths = []
    depth = 0

    for line in lines:
        depths.append(depth)
        depth += bracket_delta(line)

    index = 0

    while index < len(lines):
        line = lines[index]
        indent = indent_of(line)
        pattern = LOCAL_SPREAD_DECLARATION if indent > 0 else SPREAD_DECLARATION

        if not line.strip() or depths[index] > 0 or not pattern.match(line):
            index += 1
            continue

        depth = bracket_delta(line)

        if depth <= 0:
            index += 1
            continue

        end = index

        while depth > 0 and end + 1 < len(lines):
            end += 1
            depth += bracket_delta(lines[end])

        start = index

        if indent > 0:
            while start > 0 and attached_local_line(lines[start - 1], indent):
                start -= 1
        else:
            while start > 0 and TOP_ANNOTATION.match(lines[start - 1]):
                start -= 1

        if start > 0 and bunches(lines[start - 1]):
            previous = lines[start - 1]

            if indent == 0 or (
                indent_of(previous) == indent and not opens_block(previous)
            ):
                inserts.append(start)

        if end + 1 < len(lines):
            following = lines[end + 1]

            if indent == 0:
                if bunches(following):
                    inserts.append(end + 1)
            elif (
                indent_of(following) == indent
                and bunches(following)
                and not following.strip().startswith(")")
                and not following.strip().startswith("]")
                and not following.strip().startswith("}")
            ):
                inserts.append(end + 1)

        index = end + 1

    return inserts


def find_inserts(lines):
    inserts = set()
    depth = 0
    previous_code = None
    statement_head = None
    head_declares = False
    comment_start = None
    comment_pending = False

    for index, line in enumerate(lines):
        stripped = line.strip()
        inside_expression = depth > 0
        depth += bracket_delta(line)

        if not stripped:
            if comment_pending:
                inserts.add(comment_start)

            previous_code = None
            statement_head = None
            comment_start = None
            comment_pending = False
            continue

        if indent_of(line) == 0 and (
            needs_blank_above_doc(line, lines[index - 1] if index else None)
            or comments_a_member(lines, index)
        ):
            inserts.add(index)

        if indent_of(line) == 0 or FUNCTION.match(line):
            if comment_pending:
                inserts.add(comment_start)

            previous_code = None
            statement_head = None
            comment_start = None
            comment_pending = False
            continue

        if inside_expression:
            if depth == 0:
                previous_code = line

            continue

        if stripped.startswith("#"):
            if comment_start is None:
                comment_start = index
                comment_pending = needs_blank_above_comment(line, previous_code)

            continue

        anchor = index if comment_start is None else comment_start

        if CONTINUATION.match(line):
            comment_pending = False

        line_declares = declares(lines, index)
        opens_step = comment_start is None and needs_blank_above_var(
            line_declares, previous_code, head_declares, line
        )

        if comment_pending or opens_step or needs_blank(line, previous_code, statement_head):
            inserts.add(anchor)

        previous_code = line
        statement_head = line
        head_declares = line_declares
        comment_start = None
        comment_pending = False

    if comment_pending:
        inserts.add(comment_start)

    return sorted(inserts)

SHELL_KEYWORD = re.compile(r"^\s*(if|for|while|until|case|return|exit)\b(?!=)")
PYTHON_KEYWORD = re.compile(r"^\s*(if|for|while|return)\b")
SHELL_OPENER = re.compile(r"(\bthen|\bdo|\belse|\bin|\{|;;)$|^[^(]*\)$")
SHELL_CONTINUED = ("\\", "|", "&&", "||")
HEREDOC = re.compile(r"(?<!<)<<-?\s*[\"']?(\w+)[\"']?")
TRIPLE_QUOTES = ('"""', "'''")


def scan_script(lines, python):
    """Return a (code, inside_string) pair per line: code without comments, and whether the line starts in a string or bracket."""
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

        if starts_step and not continues_script_statement(previous_code, python) and keyword.match(code):
            inserts.add(index if comment_start is None else comment_start)

        previous_code = code
        comment_start = None

    return sorted(inserts)


def main(arguments):
    fix = "--fix" in arguments
    paths = [argument for argument in arguments if argument != "--fix"]
    failed = False

    for path in paths:
        with open(path) as handle:
            lines = handle.read().split("\n")

        if path.endswith((".sh", ".py")):
            inserts = find_script_inserts(lines, path.endswith(".py"))
        else:
            inserts = sorted(
                set(
                    find_inserts(lines)
                    + find_file_doc_wedges(lines)
                    + find_spread_declaration_inserts(lines)
                )
                | find_build_use_inserts(lines)
            )

        if not inserts:
            continue

        if fix:
            for index in reversed(inserts):
                lines.insert(index, "")

            with open(path, "w") as handle:
                handle.write("\n".join(lines))

            continue

        failed = True

        for index in inserts:
            print(f"{path}:{index + 1}: add a blank line above: {lines[index].strip()}")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
