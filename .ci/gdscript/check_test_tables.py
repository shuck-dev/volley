#!/usr/bin/env python3
"""Check that no parameter table under tests/unit expects true in some rows and false in others.
The last column is the expected answer, so a yes or no rule gets one plain test per behaviour."""

import re
import sys
from pathlib import Path, PurePosixPath

UNIT_TESTS = ("tests", "unit")
SECTION = "tests/TESTING.md, Parameterised tests"
TOKEN = re.compile(
    r"""(?P<skipped> \#[^\n]* | [ \t\r\n\\]+ )
    | "{3}[\s\S]*?"{3} | '{3}[\s\S]*?'{3}
    | "(?:\\.|[^"\\\n])*" | '(?:\\.|[^'\\\n])*'
    | \w+ | .""",
    re.VERBOSE,
)
OPENERS = ("(", "[", "{")
CLOSERS = (")", "]", "}")
DECLARATIONS = ("var", "const")


class Token:
    """A word, string or symbol, holding the tokens inside it when it is an opening bracket."""

    def __init__(self, text, line):
        self.text = text
        self.line = line
        self.inside = []


def parse(source):
    """The file's tokens without comments, nested by bracket."""
    top = []
    open_levels = [top]
    line = 1

    for match in TOKEN.finditer(source):
        text = match.group()

        if match.group("skipped") is None:
            if text in CLOSERS and len(open_levels) > 1:
                open_levels.pop()
            else:
                token = Token(text, line)
                open_levels[-1].append(token)

                if text in OPENERS:
                    open_levels.append(token.inside)

        line += text.count("\n")

    return top


def split_on_commas(tokens):
    parts = [[]]

    for token in tokens:
        if token.text == ",":
            parts.append([])
        else:
            parts[-1].append(token)

    return [part for part in parts if part]


def declared_arrays(tokens):
    """Each variable or constant assigned an array literal, by name."""
    arrays = {}

    for index, token in enumerate(tokens):
        arrays.update(declared_arrays(token.inside))

        if token.text not in DECLARATIONS or index + 1 >= len(tokens):
            continue

        # A type hint puts a few tokens between the name and its value.
        for position in range(index + 2, min(index + 7, len(tokens) - 1)):
            if tokens[position].text == "=":
                array = array_in(tokens[position + 1 : position + 2])

                if array is not None:
                    arrays[tokens[index + 1].text] = array

                break

    return arrays


def array_in(value):
    """The array literal a value consists of, looking through wrapping parentheses, or None."""

    if len(value) != 1:
        return None

    if value[0].text == "(":
        return array_in(value[0].inside)

    return value[0] if value[0].text == "[" else None


def returned_arrays(tokens):
    """The array literals each function returns, by function name."""
    returned = {}
    name = ""

    for index, token in enumerate(tokens[:-1]):
        following = tokens[index + 1]

        if token.text == "func" and following.text != "(":
            name = following.text
        elif token.text == "return":
            array = array_in([following])
            joined = index + 2 < len(tokens) and tokens[index + 2].text == "+"

            if array is not None and not joined:
                returned.setdefault(name, []).append(array)

    return returned


def is_call_of(value, functions):
    return len(value) == 2 and value[0].text in functions and value[1].text == "("


def table_argument(function, arguments):
    """The argument that holds the rows of a table call, or None."""
    position = {"named_parameters": 1, "use_parameters": 0}.get(function)

    if position is None or len(arguments) <= position:
        return None

    return arguments[position]


def tables_in(tokens, arrays, returned, owner=""):
    """Every table given to GUT, as (name, line, array token)."""

    for index, token in enumerate(tokens):
        following = tokens[index + 1] if index + 1 < len(tokens) else None

        if following is not None and token.text in (*DECLARATIONS, "func") and following.text != "(":
            owner = following.text

        if following is not None and following.text == "(":
            rows = table_argument(token.text, split_on_commas(following.inside))

            if rows is not None and len(rows) == 1 and rows[0].text in arrays:
                yield rows[0].text, token.line, arrays[rows[0].text]
            elif rows is not None and array_in(rows) is not None:
                yield owner, token.line, array_in(rows)
            elif rows is not None and is_call_of(rows, returned):
                for array in returned[rows[0].text]:
                    yield rows[0].text, token.line, array

        yield from tables_in(token.inside, arrays, returned, owner)


def expects_both_answers(table):
    answers = set()

    for row in split_on_commas(table.inside):
        columns = split_on_commas(row[0].inside) if row[0].text == "[" else []

        # A single column is an input, with no expected answer beside it.
        if len(columns) > 1:
            answers.add(" ".join(token.text for token in columns[-1]))

    return {"true", "false"} <= answers


def mixed_tables(source):
    """The (name, line) of each table whose expected answer is true in some rows and false in others."""
    tokens = parse(source)
    arrays = declared_arrays(tokens)
    tables = tables_in(tokens, arrays, returned_arrays(tokens))
    found = [(name, line) for name, line, table in tables if expects_both_answers(table)]

    return list(dict.fromkeys(found))


def is_unit_test(path):
    return path.endswith(".gd") and PurePosixPath(path).parts[: len(UNIT_TESTS)] == UNIT_TESTS


def main(paths):
    failed = False

    for path in paths:
        if not is_unit_test(path):
            continue

        for name, line in mixed_tables(Path(path).read_text(encoding="utf-8")):
            failed = True
            print(f"{path}:{line}: `{name}` expects true in some rows and false in others, "
                  f"give each behaviour its own test, see {SECTION}")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
