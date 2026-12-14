#!/usr/bin/env python3
"""Check that each GDScript class body orders its methods as engine callbacks, public methods, private helpers.
Inner classes are checked on their own. Files under tests/ also count GUT's before and after hooks as callbacks.
"""

import re
import sys

ENGINE_CALLBACKS = frozenset(
    """_accessibility_get_contextual_info _can_drop_data _draw _drop_data _enter_tree _exit_tree _finalize _get
    _get_accessibility_configuration_warnings _get_accessibility_container_name _get_allowed_size_flags_horizontal
    _get_allowed_size_flags_vertical _get_configuration_warnings _get_cursor_shape _get_drag_data
    _get_focused_accessibility_element _get_maximum_size _get_minimum_size _get_property_list _get_rid _get_tooltip
    _get_tooltip_auto_translate_mode_at _gui_input _has_point _init _initialize _input _input_event
    _integrate_forces _iter_get _iter_init _iter_next _log_error _log_message _make_custom_tooltip
    _mouse_enter _mouse_exit _mouse_shape_enter _mouse_shape_exit _notification _physics_process _pressed _process _property_can_revert
    _property_get_revert _ready _reset_state _set _set_path_cache _setup_local_to_scene _shortcut_input
    _static_init _structured_text_parser _to_string _toggled _unhandled_input _unhandled_key_input
    _validate_property""".split()
)
TEST_CALLBACKS = frozenset(["before_all", "before_each", "after_each", "after_all"])
GROUP_NAMES = ("engine callback", "public", "private")
DEFINITION = re.compile(r"^(\t*)(?:@\w+(?:\(.*?\))?\s+)*(?:(class)\s+\w+|(?:static\s+)?func\s+(\w+))")
TRIPLE_QUOTE = '"""'
# The sweep that reorders these files empties the list.
BASELINE = ".ci/method_order_baseline.txt"


def group_of(name, callbacks):
    if name in callbacks:
        return 0

    return 2 if name.startswith("_") else 1


def violations_in(path):
    callbacks = ENGINE_CALLBACKS
    normalised = path.replace("\\", "/")

    if normalised.startswith("tests/") or "/tests/" in normalised:
        callbacks = ENGINE_CALLBACKS | TEST_CALLBACKS

    with open(path, encoding="utf-8") as handle:
        lines = handle.read().split("\n")

    scopes = [{"body_indent": 0, "latest": None}]
    inside_string = False

    for number, line in enumerate(lines, start=1):
        was_inside = inside_string

        if line.count(TRIPLE_QUOTE) % 2 == 1:
            inside_string = not inside_string

        if was_inside:
            continue

        match = DEFINITION.match(line)

        if not match:
            continue

        indent = len(match.group(1))

        while len(scopes) > 1 and scopes[-1]["body_indent"] > indent:
            scopes.pop()

        if match.group(2):
            scopes.append({"body_indent": indent + 1, "latest": None})
            continue

        scope = scopes[-1]

        if scope["body_indent"] != indent:
            continue

        name = match.group(3)
        group = group_of(name, callbacks)
        latest = scope["latest"]

        if latest and group < latest[0]:
            yield number, name, group, latest

        if latest is None or group >= latest[0]:
            scope["latest"] = (group, name, number)


def baseline():
    with open(BASELINE, encoding="utf-8") as handle:
        return {line.strip() for line in handle if line.strip()}


def main(paths):
    failed = False
    skipped = baseline()

    for path in paths:
        found = list(violations_in(path))
        key = path.removeprefix("./")

        if key in skipped:
            if not found:
                failed = True
                print(f"{path}:1: no method order violations left, delete it from {BASELINE}")

            continue

        for number, name, group, latest in found:
            failed = True
            print(
                f"{path}:{number}: {GROUP_NAMES[group]} `{name}` belongs before the "
                f"{GROUP_NAMES[latest[0]]} `{latest[1]}` at line {latest[2]}"
            )

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
