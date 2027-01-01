#!/usr/bin/env python3
"""Reject abbreviated words and American spellings in the names .gd,
.py and .sh files declare, so names are spelled out in full.
No file may declare a single-letter name, a loop index or lambda parameter included.
Names a file only uses, such as engine calls or names declared elsewhere, are not checked.
The allowed short forms id, url, ui and ms are simply absent from FULL_WORDS."""

import ast
import bisect
import re
import shlex
import sys
from pathlib import Path

# The shared scanner lives in the gdscript checks folder.
sys.path.insert(0, str(Path(__file__).resolve().parent / "gdscript"))

from spacing.shell_and_python import scan_script

FULL_WORDS = {
    "arr": "array",
    "attr": "attribute",
    "btn": "button",
    "buf": "buffer",
    "cfg": "configuration",
    "cnt": "count",
    "cmd": "command",
    "ctrl": "control",
    "ctx": "context",
    "cur": "current",
    "curr": "current",
    "cwd": "working_directory",
    "dict": "dictionary",
    "dst": "destination",
    "elem": "element",
    "err": "error",
    "hdr": "header",
    "idx": "index",
    "init": "initial",
    "len": "length",
    "msg": "message",
    "num": "number",
    "obj": "object",
    "param": "parameter",
    "pdl": "paddle",
    "pid": "process_id",
    "pos": "position",
    "prev": "previous",
    "ptr": "pointer",
    "ref": "reference",
    "src": "source",
    "str": "string",
    "tmp": "temporary",
    "val": "value",
    "vel": "velocity",
}
BRITISH_DICTIONARY = Path(__file__).resolve().parent / "spelling" / "dictionary_en_gb.txt"
AMERICAN_WORDS = dict(
    line.split("->") for line in BRITISH_DICTIONARY.read_text().splitlines() if "->" in line
)
ABBREVIATIONS = {word: full for short, full in FULL_WORDS.items() for word in (short, short + "s")}

# Names a file must declare as the engine spells them.
ENGINE_NAMES = {
    "_init",
    "_initialize",
}

# Game names that predate this check, kept until a gdscript-implementer pass spells them out.
LEGACY_GDSCRIPT_NAMES = {
    "_assemble_save_dict",
    "_dispatch_save_dict",
    "_shape_idx",
    "_to_typed_int_dict",
    "apply_save_dict",
    "ARC_COLOR",
    "arc_idx",
    "btn",
    "curr_sz",
    "dict",
    "err",
    "name_str",
    "params",
    "pos_delta",
    "read_dict",
    "screen_pos",
    "slice_dict",
    "test_partners_cleared_dict_round_trip_keeps_fields_empty",
    "to_save_dict",
    "world_pos",
}

UNUSED_NAME = "_"

ALLOWLIST = {
    ".gd": ENGINE_NAMES | LEGACY_GDSCRIPT_NAMES,
    ".py": set(),
    ".sh": set(),
}

WORD_PARTS = re.compile(r"[A-Z]+(?![a-z])|[A-Z]?[a-z]+|\d+")
NAMED_NODES = {"ExceptHandler", "MatchAs", "MatchStar", "TypeVar", "ParamSpec", "TypeVarTuple"}
DUNDER = re.compile(r"__\w+__")
NAME = r"[A-Za-z_]\w*"
GD_VALUE = re.compile(rf"\b(?:var|const)\s+({NAME})")
GD_LOOP = re.compile(rf"\bfor\s+({NAME})")
GD_TYPE = re.compile(rf"\b(?:class_name|class)\s+({NAME})")
GD_ENUM = re.compile(rf"\benum\s*({NAME})?\s*\{{([^}}]*)\}}")
GD_ACCESSOR = re.compile(r"(?:^|[:,])[ \t]*set\s*\(", re.MULTILINE)
GD_CALLABLE = re.compile(rf"\b(func|signal)\s*({NAME})?\s*\(")
SH_ASSIGNMENT = re.compile(rf"({NAME})(?:\[[^\]]*\])?\+?=")
SH_REDIRECT = re.compile(r"[<>&]+")
SH_OPERATOR = re.compile(r"[;&|()]+")
SH_KEYWORDS = {"if", "elif", "then", "else", "do", "while", "until", "!", "{", "time"}
SH_DECLARERS = {"local", "declare", "typeset", "readonly", "export"}
SH_FLAG_ARGUMENTS = {
    "read": {"-p", "-d", "-n", "-N", "-t", "-u", "-i"},
    "mapfile": {"-d", "-n", "-O", "-s", "-u", "-C", "-c"},
    "readarray": {"-d", "-n", "-O", "-s", "-u", "-C", "-c"},
}
SH_FUNCTION = re.compile(
    rf"(?:^|[;&|(]\s*)(?:function\s+)?({NAME})\s*\(\s*\)|\bfunction\s+({NAME})"
)
SH_LOOP = re.compile(rf"\bfor\s+({NAME})\s+in\b")


def split_top_level(text):
    pieces = []
    depth = 0
    start = 0

    for index, character in enumerate(text):
        if character in "([{":
            depth += 1
        elif character in ")]}":
            depth -= 1
        elif character == "," and depth == 0:
            pieces.append(text[start:index])
            start = index + 1

    pieces.append(text[start:])

    return pieces


def parameter_names(text):
    for piece in split_top_level(text):
        match = re.match(rf"\s*(?:\.\.\.)?\s*({NAME})", piece)

        if match:
            yield match.group(1)


def closing_parenthesis(text, start):
    depth = 1

    for index in range(start, len(text)):
        if text[index] == "(":
            depth += 1
        elif text[index] == ")":
            depth -= 1

            if depth == 0:
                return index

    return len(text)


def gdscript_names(path):
    with open(path) as handle:
        lines = handle.read().split("\n")

    code = [line for line, _ in scan_script(lines, python=True)]
    text = "\n".join(code)
    starts = [0]

    for line in code:
        starts.append(starts[-1] + len(line) + 1)

    def line_of(offset):
        return bisect.bisect_right(starts, offset)

    for pattern in (GD_VALUE, GD_LOOP, GD_TYPE):
        for match in pattern.finditer(text):
            yield line_of(match.start(1)), match.group(1)

    for match in GD_ENUM.finditer(text):
        if match.group(1):
            yield line_of(match.start(1)), match.group(1)

        offset = match.start(2)

        for member in split_top_level(match.group(2)):
            name = re.match(rf"\s*({NAME})", member)

            if name:
                yield line_of(offset + name.start(1)), name.group(1)

            offset += len(member) + 1

    for match in GD_ACCESSOR.finditer(text):
        end = closing_parenthesis(text, match.end())

        if not text[end + 1 :].lstrip(" \t").startswith(":"):
            continue

        for name in parameter_names(text[match.end() : end]):
            yield line_of(match.end()), name

    for match in GD_CALLABLE.finditer(text):
        if match.group(2):
            yield line_of(match.start(2)), match.group(2)

        end = closing_parenthesis(text, match.end())

        for name in parameter_names(text[match.end() : end]):
            yield line_of(match.end()), name


def is_self(node):
    return isinstance(node, ast.Name) and node.id == "self"


def python_names(path):
    with open(path, "rb") as handle:
        tree = ast.parse(handle.read(), path)

    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            yield node.lineno, node.name
        elif isinstance(node, ast.arg):
            yield node.lineno, node.arg
        elif isinstance(node, ast.Name) and isinstance(node.ctx, ast.Store):
            yield node.lineno, node.id
        elif (
            isinstance(node, ast.Attribute)
            and isinstance(node.ctx, ast.Store)
            and is_self(node.value)
        ):
            yield node.lineno, node.attr
        elif isinstance(node, ast.alias) and node.asname:
            yield node.lineno, node.asname
        elif type(node).__name__ in NAMED_NODES and node.name:
            yield node.lineno, node.name


def shell_commands(code):
    try:
        lexer = shlex.shlex(code, posix=True, punctuation_chars=True)
        lexer.whitespace_split = True
        tokens = list(lexer)
    except ValueError:
        tokens = code.split()

    command = []
    redirected = False

    for token in tokens:
        if SH_OPERATOR.fullmatch(token):
            yield command
            command = []
        elif SH_REDIRECT.fullmatch(token):
            redirected = True
        elif redirected:
            redirected = False
        else:
            command.append(token)

    yield command


def shell_command_names(command):
    while command and command[0] in SH_KEYWORDS:
        command = command[1:]

    while command and SH_ASSIGNMENT.match(command[0]):
        yield SH_ASSIGNMENT.match(command[0]).group(1)
        command = command[1:]

    if not command:
        return

    if command[0] == "printf" and "-v" in command[1:-1]:
        yield command[command.index("-v") + 1]
    elif command[0] == "getopts" and len(command) > 2:
        yield command[2]
    elif command[0] in SH_FLAG_ARGUMENTS or command[0] in SH_DECLARERS:
        yield from declared_words(command)


def declared_words(command):
    skipped = SH_FLAG_ARGUMENTS.get(command[0], set())
    words = iter(command[1:])

    for word in words:
        if word in skipped:
            next(words, None)

            continue

        match = re.match(NAME, word)

        if not word.startswith("-") and match:
            yield match.group(0)


def shell_names(path):
    with open(path) as handle:
        lines = handle.read().split("\n")

    for index, (code, inside) in enumerate(scan_script(lines, python=False)):
        if inside and not code:
            continue

        for match in SH_FUNCTION.finditer(code):
            yield index + 1, match.group(1) or match.group(2)

        for match in SH_LOOP.finditer(code):
            yield index + 1, match.group(1)

        for command in shell_commands(lines[index]):
            for name in shell_command_names(command):
                yield index + 1, name


def words_in(name, allowed, table):
    if name in allowed:
        return []

    return [part.lower() for part in WORD_PARTS.findall(name) if part.lower() in table]


def names_in(path):
    if path.endswith(".py"):
        return ((line, name) for line, name in python_names(path) if not DUNDER.fullmatch(name))

    if path.endswith(".gd"):
        return gdscript_names(path)

    return shell_names(path)


def main(paths):
    failed = False

    for path in paths:
        allowed = ALLOWLIST[path[path.rindex(".") :]]

        for line_number, name in names_in(path):
            if len(name) == 1 and name != UNUSED_NAME:
                failed = True
                print(f"{path}:{line_number}: spell out the single-letter name `{name}` as a word")

            for word in words_in(name, allowed, ABBREVIATIONS):
                failed = True
                print(
                    f"{path}:{line_number}: spell out `{word}` "
                    f"as `{ABBREVIATIONS[word]}` in `{name}`"
                )

            for word in words_in(name, allowed, AMERICAN_WORDS):
                failed = True
                print(
                    f"{path}:{line_number}: spell `{word}` as `{AMERICAN_WORDS[word]}` in `{name}`"
                )

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
