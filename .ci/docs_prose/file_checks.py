"""Decide which docs files are in scope and run every rule on one."""

from docs_prose.prose_rules import check_prose
from docs_prose.spike_rules import check_name, check_sections

DOCS_ROOT = "docs/"
PRIVATE_ROOT = "docs/private/"


def in_scope(path):
    return path.startswith(DOCS_ROOT) and path.endswith(".md") and not path.startswith(PRIVATE_ROOT)


def check_file(path, lines, changed=None):
    findings = check_name(path) + check_sections(path, lines) + check_prose(lines, changed)

    return sorted(findings, key=lambda finding: (finding[1], finding[2]))
