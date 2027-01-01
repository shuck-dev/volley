"""Tell from a claude run's stream-json output whether the account had spent its usage limit."""

import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "preflight"))

from diagnosis import stream_events

# The exit code by which a preflight says it failed on a spent limit, the EX_TEMPFAIL of sysexits.h.
LIMIT_SPENT_EXIT = 75
TOO_MANY_REQUESTS = 429
# A run that stopped at one of these was working until its own cap, whatever the account said.
OWN_CAP_SUBTYPES = ("error_max_turns", "error_max_budget_usd")
# The job uploads this file, so the report does not count a run the limit ended against its bug.
SPENT_MARKER = "limit-spent"


def record_both_spent():
    """Leave the marker that says the fallback account, the last one, has spent its limit too."""

    (Path(os.environ["RUNNER_TEMP"]) / SPENT_MARKER).touch()


def is_rejection(event):
    """Return whether the event says the limit stopped the account,
    so paid extra usage is not carrying it on."""

    info = event.get("rate_limit_info")

    if event.get("type") != "rate_limit_event" or not isinstance(info, dict):
        return False

    return info.get("status") == "rejected" and info.get("isUsingOverage") is not True


def is_limit_spent(stream_text):
    """Return whether the run failed because of the usage limit.

    A 429 counts with no rejected event, as nobody has captured what a spent limit prints."""

    events = list(stream_events(stream_text))
    result = next((event for event in reversed(events) if event.get("type") == "result"), {})
    subtype = result.get("subtype")

    if subtype in OWN_CAP_SUBTYPES or (subtype == "success" and not result.get("is_error")):
        return False

    return result.get("api_error_status") == TOO_MANY_REQUESTS or any(map(is_rejection, events))
