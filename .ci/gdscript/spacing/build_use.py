"""Find where a run of var declarations and the lines that use them need a blank line."""

import re

from spacing.line_text import ANNOTATION, TREE_ENTRY, bracket_delta, declares, indent_of

VAR_DECLARATION = re.compile(r"^(\t+)var\s+(\w+)")
FIRST_NAME = re.compile(r"^\t*(\w+)")
STEP_EXEMPT = re.compile(r"^\s+(#|elif\b|else\s*:|if\b|for\b|while\b|match\b|return\b|await\b)")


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
