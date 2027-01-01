"""Render the version issue body and the Godot verdict in it."""

import godot_compat

from versions.addon_support import AddonSupport
from versions.pins import Result


def godot_status(
    support: list[AddonSupport],
    target_text: str,
    compat: godot_compat.CompatResult | None,
) -> str:
    """Ready needs every addon declared, or a passing suite, and never a failed or unrun one.

    A compat of None means no suite was expected, as in a local run. A suite that did not
    run is blocking, because Ready on an unrun check fails open.
    """
    blockers = [f"{addon.name} ({addon.declared})" for addon in support if not addon.supported]
    status = None if compat is None else compat.status

    if status == "passed" and blockers:
        verdict = f"Ready (suite passes; addons do not declare support): {', '.join(blockers)}."
    elif status in (None, "passed") and not blockers:
        verdict = f"Ready: every addon supports Godot {target_text}."
    else:
        reasons = []

        if status == "failed":
            reasons.append("the suite fails")

        if status == godot_compat.COULD_NOT_RUN:
            reasons.append("the suite did not run")

        verdict = f"Blocked: {', '.join(reasons + blockers)}."

    if compat is None:
        return verdict

    return f"{verdict} Suite on Godot {target_text}: {godot_compat.describe_result(compat)}."


def render_body(
    results: list[Result],
    support: list[AddonSupport],
    compat: godot_compat.CompatResult | None,
) -> str:
    lines = [
        "These pinned versions are behind upstream and Dependabot does not track them.",
        "",
        "| Name | Ours | Latest | Declared in | Note |",
        "| --- | --- | --- | --- | --- |",
    ]

    for result in results:
        if not (result.behind or result.error):
            continue

        files = ", ".join(f"`{file}`" for file in result.pin.files)

        if result.error:
            lines.append(f"| {result.pin.name} | {result.ours} | could not check | {files} | |")

            continue

        note = result.pin.bump_note

        if result.pin.name == "Godot":
            note = f"{godot_status(support, result.latest, compat)} {note}"

        lines.append(f"| {result.pin.name} | {result.ours} | {result.latest} | {files} | {note} |")

    if support:
        godot = next(result for result in results if result.pin.name == "Godot")
        lines += [
            "",
            f"Addon support for Godot {godot.latest}, from each addon's upstream README.",
            "The branch columns show upstream activity and never change Ready or Blocked.",
            "",
            (
                "| Addon | Latest | Declared Godot support | "
                "Supports | Newest version branch | Default branch |"
            ),
            "| --- | --- | --- | --- | --- | --- |",
        ]
        lines += [
            (
                f"| {addon.name} | {addon.latest} | {addon.declared} | "
                f"{'yes' if addon.supported else 'no'} | "
                f"{addon.version_branch} | {addon.default_branch_activity} |"
            )
            for addon in support
        ]

    return "\n".join(lines) + "\n"
