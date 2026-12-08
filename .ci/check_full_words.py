#!/usr/bin/env python3
"""Reject abbreviated words in .gd, .py and .sh identifiers, so names are spelled out in full.
The allowed short forms id, url, ui and ms are simply absent from FULL_WORDS."""

import re
import sys
import tokenize

from check_gd_spacing import scan_script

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
ABBREVIATIONS = {word: full for short, full in FULL_WORDS.items() for word in (short, short + "s")}

# Names an engine or the standard library defines, which the code must spell as they are.
ENGINE_NAMES = {
    "RefCounted",
    "ERR_FILE_EOF",
    "_init",
    "len",
    "str",
    "str_to_var",
    "var_to_str",
    "inst_to_dict",
    "dict_to_inst",
}
STANDARD_LIBRARY_NAMES = {
    "__init__",
    "__str__",
    "__repr__",
    "__len__",
    "__dict__",
    "__enter__",
    "__exit__",
    "__iter__",
    "__next__",
    "__getitem__",
    "__setitem__",
    "__contains__",
    "__eq__",
    "__hash__",
    "__call__",
    "cwd",
    "dict",
    "len",
    "str",
}
# Names the shell receives from GitHub Actions and the runner.
ENVIRONMENT_NAMES = {
    "GITHUB_ACTION",
    "GITHUB_ACTOR",
    "GITHUB_BASE_REF",
    "GITHUB_ENV",
    "GITHUB_EVENT_NAME",
    "GITHUB_EVENT_PATH",
    "GITHUB_HEAD_REF",
    "GITHUB_OUTPUT",
    "GITHUB_PATH",
    "GITHUB_REF",
    "GITHUB_REF_NAME",
    "GITHUB_REPOSITORY",
    "GITHUB_RUN_ID",
    "GITHUB_SHA",
    "GITHUB_STEP_SUMMARY",
    "GITHUB_WORKSPACE",
    "RUNNER_OS",
    "RUNNER_TEMP",
    "RUNNER_TOOL_CACHE",
    "RUNNER_WORKSPACE",
}

# Game names that predate this check, kept until a gdscript-implementer pass spells them out.
LEGACY_GDSCRIPT_NAMES = {
    "_assemble_save_dict",
    "_dispatch_save_dict",
    "_init_position_buffer",
    "_shape_idx",
    "_to_typed_int_dict",
    "_to_typed_string_name_dict",
    "apply_save_dict",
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

ALLOWLIST = {
    ".gd": ENGINE_NAMES | LEGACY_GDSCRIPT_NAMES,
    ".py": STANDARD_LIBRARY_NAMES,
    ".sh": ENVIRONMENT_NAMES,
}

IDENTIFIER = re.compile(r"(?<![\w$.\-/])\$?\{?([A-Za-z_]\w*)")
WORD_PARTS = re.compile(r"[A-Z]+(?![a-z])|[A-Z]?[a-z]+|\d+")


def abbreviations_in(name, allowed):
    if name in allowed:
        return []

    return [part.lower() for part in WORD_PARTS.findall(name) if part.lower() in ABBREVIATIONS]


def python_names(path):
    with open(path, "rb") as handle:
        for token in tokenize.tokenize(handle.readline):
            if token.type == tokenize.NAME:
                yield token.start[0], token.string


def script_names(path, python):
    with open(path) as handle:
        lines = handle.read().split("\n")

    for index, (code, inside) in enumerate(scan_script(lines, python)):
        if inside and not code:
            continue

        for match in IDENTIFIER.finditer(code):
            yield index + 1, match.group(1)


def names_in(path):
    if path.endswith(".py"):
        return python_names(path)

    return script_names(path, python=path.endswith(".gd"))


def main(paths):
    failed = False

    for path in paths:
        allowed = ALLOWLIST[path[path.rindex(".") :]]

        for line_number, name in names_in(path):
            for word in abbreviations_in(name, allowed):
                failed = True
                print(f"{path}:{line_number}: spell out `{word}` as `{ABBREVIATIONS[word]}` in `{name}`")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
