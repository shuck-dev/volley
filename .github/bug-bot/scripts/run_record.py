"""Read a stage's run record, and word model text so it is safe to publish."""

import re

from stages import GAVE_UP_SUBTYPES

TEXT_LIMIT = 2000


def fenced(text, limit=TEXT_LIMIT):
    """Put model or issue text in a code fence, capped,
    so nothing in it renders as a link or image."""

    shown = text if len(text) <= limit else text[:limit] + " [cut]"
    longest_run = max((len(run) for run in re.findall(r"`+", shown)), default=0)
    fence = "`" * max(3, longest_run + 1)

    return f"{fence}text\n{shown}\n{fence}"


def bot_tried(run):
    """Return whether the run got as far as working the bug,
    so an outage or usage limit is false."""

    return run["withheld"] or not run["failed"] or run["subtype"] in GAVE_UP_SUBTYPES
