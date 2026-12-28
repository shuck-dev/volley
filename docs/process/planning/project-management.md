# Project management

How Shuck shapes, sizes, splits, names, and orders Linear projects, estimates an initiative's end, and reports health. Issue-level guidance lives in [`issue-writing.md`](issue-writing.md); project management covers the layer above.

## What a project holds

A project holds every issue about one thing. Court covers the equip loop, the court visuals, and the court sfx. Cast covers concept art, animation, and character audio. Workshop covers the tinkerer's corner end to end: the space, the character, the mechanics, the sound.

Projects are thing-based and span disciplines. Art, tech and audio work for the same thing lives in the same project so the work around that thing stays coherent.

## How to size

A project should fit inside one milestone's worth of work. If the scope can't ship together, it's probably two things, not one.

Foundations (Art Foundation, Music Direction) and ops projects (Demo Release, Security Hygiene) are exceptions. They exist to enable other projects or to carry cross-cutting work and are sized by the window they own, not by a single shipping milestone.

## When to split, when not to

Split when the project has grown past one milestone, when two scopes inside it now have different target dates, or when the work has diverged into two things that happen to share a name. A project that is off track may also be split (see [Health updates](#health-updates)).

Keep a project whole across disciplines. Court art and Court tech issues share one Court project, ordered with priority and `blocks`.

## Naming

Project names are Title Case, two words max. "Art Foundation", "Game Feel", "Partner Unlock". If the concept needs more words, pick a tighter noun or split it into sibling projects. If splitting, each sibling follows the same rule.

## Ordering work across projects

Three levers, in order of preference:

1. **`blocks` between issues.** Use this when a specific deliverable in one project gates a specific deliverable in another. The dependency is explicit and survives re-planning.
2. **Cycles.** Josh places a project's issues into the active cycle when they're ready to ship. Unstarted projects stay in Backlog.
3. **Priority.** Use within a project to order issues that share a cycle. Avoid using priority across projects as a substitute for `blocks`.
## Project dates

`startDate` and `targetDate` on a Linear project express the initiative's timeline: when that project needs to land for the initiative to hit its own deadline. Josh owns those dates. Agents do not set or change them, on any project, including new ones.

Move a date only when a project is done (it goes to Completed, `completedAt` carries the real closure date, the original `targetDate` stays as a historical marker) or when a project is confirmed behind and Josh directs the reschedule. A stale-looking date on an open project is a live signal, not noise.

Warn when a project has no dates. A missing `startDate` or `targetDate` is a gap to surface in cycle prep or health reads, so Josh can set it against the initiative timeline.

## Projection

A project is created only once its work is known, and to fill cycles. The projection estimates how many cycles the initiative has left, including the work not known yet. It uses two numbers:

- **Pace:** the number of projects finished per cycle. Contracted work that runs alongside is left out of both the pace and the projects left.
- **Allowance:** the number of projects expected but not known yet, such as polish.

The projection is the projects left plus the allowance, divided by the pace. Josh sets the initiative's target date from it. A new project uses up the allowance first. Once the allowance is gone, each new project lengthens the projection. Polish is not cut to make a date.

The pace is adjusted as projects finish. After every four cycles, it is reset to the projects finished in those cycles divided by four.

The initiative's description holds only what has no other home. The pace and the allowance are there because Linear has no field for them.

## Health updates

At the end of each cycle, every project in progress and the active initiative get an update in Linear. An update has a health colour and up to four sentences.

| Health | Meaning |
|---|---|
| On track | The remaining work fits the target date. |
| At risk | The remaining work fits only if something changes. The update names the change. |
| Off track | The remaining work does not fit. Josh moves the date or splits a project. |

An update records the project management judgement that Linear cannot show: how sure the date is, which decision was made and why, and what is protected. It leads with a number, then says what the number means and what was decided. A number already visible in Linear appears only where the judgement rests on it. A project with nothing to add gets the colour alone.

An example for a project at risk:

> Two test frames were delivered in 8 days, and 8 animation states remain. Scope was raised from 3 issues to 5, so that proportions are settled before animation begins. The date is met only if the remaining frames are delivered faster than the test frames were. Extra code time would not shorten that work.

Blockers and ordering problems are raised when they are found, not held for the update.

## Cycle management

Cycles are the scheduling layer below projects. Shuck's cycles are two weeks long, run Tuesday through Monday, and use the Monday before the next cycle as a buffer day for closeout and planning.

**Only the current cycle is planned.** The next cycle exists with a name for continuity but its contents are not chosen ahead of time. Plan a cycle when it becomes current; treat "prep the next cycle" as naming it, not populating it.

**Cycles are named alphabetically after famous puppets.** One letter per cycle, marching A → Z. Check the most recent cycle's letter before proposing the next one (for example, if the last named cycle was Bobo, the next is a C puppet).

**Cycle descriptions are flat short sentences.** Linear's compact cycle preview collapses markdown lists and renders bullet characters as literal text, so no "Goals:" header, no bullet list, one flat line of full-stop-separated sentences.

**Any project with a target date inside a cycle must be either scoped into that cycle or have its dates moved.** Don't let a project silently miss its `targetDate`: either promote its remaining issues to Ready and pull them into the cycle, or Josh moves the dates. This applies to parallel and foundation projects too.

**Promote to Ready before entering the cycle.** Backlog is unscoped; issues move to Ready once they have everything a human or the headless bot needs to pick them up (spec, AC, design links via Linear's native attachment fields, any `blocks` or `relatedTo` wired). Only then do they enter the cycle.
