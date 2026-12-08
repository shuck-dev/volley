#!/usr/bin/env python3
"""Reject abbreviated words in .gd, .py and .sh identifiers, so names are spelled out in full."""

import re
import sys
import tokenize

from check_gd_spacing import scan_script

ALLOWED_SHORT_FORMS = {"id", "url", "ui", "ms"}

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
ABBREVIATIONS = {
    word: full for short, full in FULL_WORDS.items() for word in (short, short + "s") if word not in ALLOWED_SHORT_FORMS
}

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
STANDARD_LIBRARY_NAMES = {"cwd", "dict", "len", "str"}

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
    ".sh": {"pid"},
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
