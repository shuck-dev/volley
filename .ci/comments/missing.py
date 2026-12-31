"""Find game scripts whose class, exports or public functions lack a docstring."""

import re

GAME_SCRIPT = re.compile(r"^(\./)?scripts/.*\.gd$")
ANNOTATIONS = r"(@\w+(\([^)]*\))?\s+)*?"
EXPORT = re.compile(r"^\s*" + ANNOTATIONS + r"@export(?!_(group|subgroup|category)\b)")
PUBLIC_FUNCTION = re.compile(r"^\s*" + ANNOTATIONS + r"(static\s+)?func\s+(?!_)\w+")
ANNOTATION_ONLY = re.compile(r"^\s*@(?!export_(group|subgroup|category)\b)\w+(\(.*\))?\s*$")
# A blank line, a lone class annotation, or the extends or class_name line.
CLASS_LINE = re.compile(r"^(@(tool|abstract|static_unload|icon\([^)]*\))\s*)*((class_name|extends)\b.*)?$")

NO_CLASS_DOC = "class has no ## doc, say what it is in one sentence above class_name, or below extends with a blank line after"
NO_EXPORT_DOC = "@export has no ## doc, say what it sets in one sentence on the line above"
NO_FUNCTION_DOC = "public function has no ## doc, say what it does in one sentence above it, or prefix _ if only this script calls it"


def has_class_doc(lines):
    index = 0

    while index < len(lines) and (CLASS_LINE.match(lines[index]) or re.match(r"#(?!#)", lines[index])):
        index += 1

    if index == len(lines) or not lines[index].startswith("##"):
        return False

    while index < len(lines) and lines[index].startswith("##"):
        index += 1

    # A block that touches a member documents that member instead.
    return index == len(lines) or CLASS_LINE.match(lines[index]) is not None


def has_doc_above(lines, index):
    above = index - 1

    while above >= 0 and ANNOTATION_ONLY.match(lines[above]):
        above -= 1

    return above >= 0 and lines[above].lstrip().startswith("##")


def find_missing_docstrings(lines, path):
    """Undocumented declarations in a game script as (line index, message)."""

    if not GAME_SCRIPT.match(path):
        return []

    found = [] if has_class_doc(lines) else [(0, NO_CLASS_DOC)]

    for index, line in enumerate(lines):
        for declaration, message in ((EXPORT, NO_EXPORT_DOC), (PUBLIC_FUNCTION, NO_FUNCTION_DOC)):
            if declaration.match(line) and not has_doc_above(lines, index):
                found.append((index, message))

    return found
