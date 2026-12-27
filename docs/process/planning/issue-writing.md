# Issue Writing Guide

How we write issues so anyone can pick up work without a briefing call: contributors arriving cold from a link. The goal is issues that describe outcomes clearly enough for a stranger to make good decisions, without locking them into one solution.

Shuck plans internally in Linear and mirrors the public work to GitHub issues. Open-source contributors work through GitHub, which has everything needed to pick up and ship an issue. The "For contributors" section below is the short version for contributors.

**Stranger test.** Before filing, imagine the issue is the only context a first-time contributor will have. They have the repo, the design docs, and the issue. They cannot ask you a question and get an answer within the hour. Can they tell what "done" looks like, what is in scope, and what is out of scope? If not, the issue is not ready.

---

## Reading issues

If you have landed here as a contributor, welcome. Reading an issue well lets you dive in with confidence. The practical side, picking up an issue, running the project, submitting a PR, lives in [`CONTRIBUTING.md`](../../../CONTRIBUTING.md).

**Issue shape.** Every issue carries a label from the [intent taxonomy](labels.md): `feature`, `spike`, `bug`, `concept`, `asset`, `sfx`, `narrative`, or `spec`. The label tells you what kind of output is expected and what kind of work it is. The body tells you what done looks like. If the label and the body disagree, ask in the thread; the body usually wins.

**Acceptance criteria are the contract.** If the AC is met, the issue is done. If any of it is unclear, ask in the issue thread before opening a PR; we would rather answer a question than ask for a rework.

**Good first issues.** The `good first issue` label is community-driven. If you pick up an issue that turned out to be small, well-scoped, and approachable for a newcomer, add the label on your way out so the next person can find it. Any unassigned issue is open for contribution regardless.

---

## Principles

Applies to every issue, whatever its kind of work.

**Write outcomes, not tasks.** An issue describes what the system, player, or asset will look like when the work is done. It does not describe the steps or the files. Inspired by Mike Cohn's reminder that stories named "update the database" are tasks in disguise.

**Acceptance criteria are testable observations.** Each line is something a reviewer can check by looking at the game, the asset, or the player's behaviour. Avoid method names, file paths, and references to current code. Someone picking up the issue a month later, or a contributor who has never opened the project, should still be able to tell when it is done.

**Link the context a stranger needs.** Link the design doc, the [art bible](https://github.com/shuck-dev/volley/blob/main/docs/process/art/bible.md), the parent artifact, the bug's originating feature. Do not say "see the kit design"; paste an absolute GitHub URL like `https://github.com/shuck-dev/volley/blob/main/docs/kit/INDEX.md`. Absolute URLs survive both Linear and GitHub; repo-relative paths only resolve on GitHub and break when the issue mirrors across.

**Name the scope boundary.** A good issue says what is in and what is out. "Walk-off, equip pose, walk-on. Not in scope: the drag-and-drop tech (#141), the character concepts (#95)." Scope boundaries protect a new contributor from accidentally expanding the work and from cutting too deep. Use `#N` GitHub issue references when cross-linking issues; GitHub renders them as links, and Linear's GitHub integration resolves them when the issue mirrors.

**Leave room for conversation, but publish the conversation.** Borrowed from Ron Jeffries' Three Cs (card, conversation, confirmation): the issue is a promise of a conversation. For a contributor, the conversation has to happen in the issue thread or the linked design doc; verbal context does not reach them. Over-specifying still kills iteration, so leave room, and document decisions in comments as they happen.

**Titles are short and punchy.** Aim for 50 characters or fewer. Symptoms, qualifiers, file paths, and context belong in the body. "Timeout and Equip" reads better than "Implement the timeout system so the main character can equip items". Name the subject of the work in plain words, not the method or the artifact you imagine producing: "Play Animation Exploration", not "Animatic concept for animation dynamics". Craft jargon in a title (animatic, easing, on-twos) narrows the work before it has started.

**A title makes sense before the issue is read.** For player-facing work, name what the player gets or meets, not the place, screen or widget that shows it. For an issue about rewards waiting when the player comes back to the game, write "Rewards on Return", not "Court on Return", which names where they appear. Give related issues a shared word: "Post-Session Rewards" and "Rewards on Return" read as one set.

**INVEST as a sanity check.** Independent, Negotiable, Valuable, Estimable, Small, Testable (Bill Wake, 2003). Use it to spot issues that should be split, merged, or rewritten. Independence matters extra for open-source: a contributor should be able to ship the issue without a long chain of dependencies pulling them into unrelated systems.

**The `good first issue` label is community-driven.** Contributors add it themselves to issues that turned out to be approachable for newcomers. Maintainers do not curate it. Any unassigned issue is implicitly open for contribution.

---

## The intent labels

The label set is trimmed to the intents in real use. Each label names a kind of work and the output expected:

| Kind of work | Labels                       |
| ------------ | ---------------------------- |
| tech         | `spike`, `feature`, `bug`    |
| art          | `concept`, `asset`           |
| audio        | `sfx`                        |
| writing      | `narrative`                  |
| design       | `spec`                       |

### Explore first

Some issues answer a question before any output is committed: can we, how would we, what would this feel like. A `spike` (tech) or `concept` (art) carries this shape, and a `spec` works an open design question toward a realised idea. The artifact (a writeup, a concept sketch, a prototype) is evidence of the answer, not the point.

"Done" means the question is answered and a decision is documented. Coverage matters more than polish. A prototype that kills three options and points at a fourth is a win.

We work prototype first. A design doc on an exploring issue is an idea and its rough shape, not a spec; play settles the details. See [Design Docs](../design-docs.md).

Timebox exploratory work. Kent Beck's original spike, in *Extreme Programming Explained* (1999), is time-bounded investigation producing knowledge, not shippable code.

### Then produce

A concrete, finished thing enters the game: a feature, an asset, an sfx, a piece of narrative. Acceptance criteria describe the shipped artifact's observable behaviour or qualities.

Clinton Keith (*Agile Game Development with Scrum*, 2nd ed. 2020) points out that game production issues must carry experiential criteria alongside functional ones. A feature that runs and compiles can still fail review because the feel is off. Leave room for that: "the rally feels continuous", "the walk-off reads as stepping out of play".

### Bug

Separate shape. A bug is a system that has drifted from intended behaviour. The issue restores intent.

Repro steps lead everything else. Simon Tatham (*How to Report Bugs Effectively*, 1999) and Joel Spolsky (*Painless Bug Tracking*, 2000) agree: without a reliable reproduction path, a bug is not actionable. State what should happen, then what actually happens, then the environment in which you saw it.

Acceptance criteria confirm the bug is gone and nothing adjacent regressed.

---

## By kind of work

### Tech

Labels: `spike`, `feature`, `bug`.

**Spike** (explore). Question-led. Output is a written recommendation: option A vs B, with reasoning, risks, and a suggested path. Spikes answer "can we" or "how would we" before a feature is written against them. Keep them small; if a spike looks large, it probably contains a feature underneath.

A spike for a feature that does not yet exist in the game is filed as at least two issues: one design spike (shape, feel, player experience, narrative framing) and one tech spike (feasibility, architecture, dependencies). Design and tech questions drag each other sideways when they share an issue; the split lets each run at its own pace and produces two clean writeups. The feature issue is drafted against both spike outputs, after they resolve. Spikes that investigate a single existing system (a perf regression, a refactor question) do not need to split.

**Feature** (produce). Most features at Shuck are System Stories because they describe internal capability. Player-facing interaction uses User Story form. Either way, AC describes observable system or player outcomes. Insomniac's engineering practice (Mike Acton, GDC 2014–2019) adds target platform and frame-time budget to issues touching the runtime; adopt the same discipline when perf is load-bearing.

**Bug** (restore). The Bug template under "Templates" below is the full shape. Regressions block their originating feature.

### Art

Labels: `concept`, `asset`.

The reference for art work is the [art bible](https://github.com/shuck-dev/volley/blob/main/docs/process/art/bible.md): a living document of silhouette rules, palette, line, mood, era, faction. Issues lean on the bible rather than repeating it. Chris Solarski (*Drawing Basics and Video Game Art*, 2012) and Riot's public art team posts set the pattern.

**Concept** (explore). Concept work. Carries: function in world, silhouette and read at distance, mood words, reference board, constraints (palette band, era, faction). "Done" is when the concept answers the direction question the art director asked, per Samwise Didier (Blizzard, GDC) and Jaime Jones (Bungie, GDC 2018). Polish is not the point; coverage of options is.

**Asset** (produce). Finished visual element for integration. Adds the specs a concept deliberately omits: rig compatibility, LOD count, naming, engine slot. "Done" is in-engine integration pass, not file delivery. An asset sitting in a folder that isn't loaded does not count.

### Writing

Label: `narrative`.

Hannah Nicklin (*Writing for Games*, 2022), Emily Short's blog, and Steve Ince (*Writing for Video Games*, 2006) are the primary references for writing issues.

**Narrative**. Author narrative docs: character profiles, outlines, lore, scenes, barks, UI copy, codex entries. Carries scene goal, required information beats (what must the player know after this), word or line budget, branch count, barks needed. Ince's 2006 clause, "what must the player know after this scene", is the most useful AC anchor.

### Design

Label: `spec`.

Jesse Schell (*The Art of Game Design*, 3rd ed. 2019) and Raph Koster (*A Theory of Fun*, 2004) frame design work as answering an open question toward a realised idea.

**Spec**. Sketch how a feature could work, far enough to prototype it. Open direction question; output is a short [design doc](../design-docs.md) (the idea and the shape) and the issues to build the first playable version. Jonathan Blow and Jenova Chen push "playable question" as the artifact: a prototype that lets everyone feel the answer, not read it. "Done" is the question answered. Design has no produce label of its own because design output is always a spec, and a design decision ships through a `feature`, `asset`, `sfx` or `narrative` issue.

### Audio

Label: `sfx`.

Ariel Gross (*The Audio Manager's Handbook*, 2017) is the standard reference. Consensus on SFX briefs is tight: the industry agrees on the fields.

A SFX brief carries trigger event, function (feedback, ambience, UI, diegetic), emotional tone, reference, variation count, length, priority and voice-stealing rules, and middleware event name. Akash Thakkar (GDC 2017, 2019) adds "what does the player need to know from this sound" as the function clause. Joanna Fang (Naughty Dog, GDC 2018) stresses physical material, surface, and force for diegetic sfx.

`sfx` is the only audio label at Shuck. Exploration folds into variation count or a separate prototype pass.

---

## Templates

### User Story (player-facing feature, narrative when content is player-facing)

```
As a [role]
I want [capability]
So that [benefit]

**Acceptance Criteria:**
- [ ] ...
```

### System Story (internal feature, concept, asset, sfx, spec)

```
[ACTION-VERB] [statement of what the system/asset does]
So that [benefit or reason]

**Acceptance Criteria:**
- [ ] ...
```

### Spike

```
SPIKE: [question]
So that [downstream decision that depends on the answer]

**Open questions:**
* ...

**Deliverable:** written recommendation covering the open questions.

**Timebox:** 1 to 2 days.
```

### Bug

```
**Summary:** [One-line description of the bug]

**Steps to Reproduce:**
1.
2.
3.

**Expected Behavior:**
[What should happen]

**Actual Behavior:**
[What actually happens]

**Environment:**
- Scene: [e.g. res://scenes/GameMain.tscn]
- Conditions: [e.g. "only when upgrade purchased", "after round 2"]

**Acceptance Criteria:**
- [ ] [Specific, testable condition that confirms the bug is fixed]
- [ ] No regression in related systems
```

### Worked example

A template is easier to follow with a filled-in version next to it, so here is the user-story shape applied to a real issue. Title under fifty characters, body under twelve lines, and acceptance criteria written so anyone with a build of the game can check each line by playing.

> **Title:** Equip flow with kit cap
>
> As the player,
> I want to drag gear onto the character during the timeout window.
> So that I can shape my kit between rallies.
>
> **Acceptance Criteria:**
>
> - [ ] During the equip window, dragging a gear item onto the character equips it.
> - [ ] When the kit is full, the character refuses the drop and the item bounces back to where the drag started.
> - [ ] Dragging an equipped item back to the rack unequips it and frees its slot.
> - [ ] Outside the equip window, the character does not accept or react to dropped gear.

Notice that the criteria name what the player sees, not the classes, signals, or fields underneath. That is the part that matters: a contributor verifying their own work, or a reviewer signing off, can answer each line by playing rather than by reading source. It also means the issue survives a refactor; if the implementation changes but the player experience does not, the AC is still met.

---

## Writing for open-source contributors

The project is developed openly. Issues are public, and strangers land on them from search engines, social posts, or the "good first issue" feed. A few extra habits keep those issues useful.

**Assume no context at all.** The contributor has not read the design docs, has not played the game, does not know what a "timeout" means in our vocabulary. Link and define, briefly, anything that would otherwise require tribal knowledge. The first sentence of the issue body should tell a stranger what this piece of the game is.

**State the kind of work and the label plainly.** "This is an art asset issue. We need a 2D sprite sheet." or "This is a tech feature issue. We need a new signal wired into the game loop." Labels are data; the body tells a human what the labels mean for them.

**Give entry points into the codebase.** Not "implement this in the shop system", but "the shop system lives in `scenes/shop/`; the current entry point is `scripts/shop/shop.gd`. You will most likely touch these files, though you are welcome to restructure." Contributors save hours if the starting path is named.

**Make the merge criteria concrete.** Beyond acceptance criteria, what does a reviewer check? Tests green, lint green, manual playtest of the affected scene, screenshots for UI changes. State it if the issue has anything beyond the project defaults in [`CONTRIBUTING.md`](../../../CONTRIBUTING.md).

**Close the loop in public.** When an issue lands, the PR link, the release it shipped in, and a thank-you in the issue thread make the next contributor more likely to engage. A closed issue with no trail is demotivating.

---

## GitHub issue reference

For open-source contributors, the standard view of an issue is on GitHub. Here is what GitHub issues support and how we use each feature.

**Title and body.** The body is Markdown. Images, code blocks, links, and headings all render. Keep the title short; put detail in the body.

**Labels.** Applied per issue. Our set is listed in "By kind of work" above. Each label's description leads with its group (`tech:`, `art:`, `audio:`, `writing:`, `design:`) so the family reads at a glance. `good first issue` is applied by contributors themselves to issues that turned out to be approachable.

**Assignees.** An issue with an assignee is being worked on. An unassigned issue is open for anyone to claim by commenting. Self-assignment works if you have push access; otherwise comment and a maintainer will assign you.

**Milestones.** We use milestones to group issues by release milestone: Prototype, Alpha, Beta, Polish, v1, Future Updates.

**Linked pull requests.** A PR names its issue in the branch name, at the end of its title and in the last line of its body, `Closes #1444.`. That line links the two, and the issue closes when the PR that finishes the work merges. [`CONTRIBUTING.md`](../../../CONTRIBUTING.md) has the full format.

**Task lists.** Acceptance criteria use Markdown task list syntax (`- [ ]`). GitHub renders these as checkboxes and tracks progress in the issue list.

**Mentions.** `@username` notifies a contributor. Use sparingly; prefer letting the issue speak for itself.

**Issue templates.** New issues filed on GitHub use our templates from `.github/ISSUE_TEMPLATE/`, one per intent (feature, bug, spike, and so on), each matching the shapes in "Templates" below.

**Reactions and comments.** Comments capture conversation and decisions. Reactions (`+1`, eyes, heart) signal interest without adding noise. An issue thread is the durable record of how the work was scoped.

---

## Linear conventions

Internal to Shuck. Covers cycles, estimates, priority, and typed relationships that Shuck tracks alongside the public GitHub view.

**New issues go to Backlog, no cycle.** Josh promotes issues to Ready and adds them to cycles. Triage is for external/incoming issues only, not for our own work.

**Labels by kind of work.** Pick the most specific label that fits the intent and the kind of work. If in doubt between `feature` and `spike`, ask whether there is a committed output (feature) or an open question (spike). Between `spec` and `feature`, ask whether the work answers how something should behave (spec) or builds it (feature).

**Fibonacci estimates.** 1, 2, 3, 5, 8, 13, 21. Bugs are 0. Spikes are 1. Stories stay unpointed until Josh sizes them.

**Blocks, not relatedTo.** Regressions block their feature issue. Foundation issues (style guides, pipelines, specs, spikes) block the asset, integration, and implementation work that depends on them. An issue linked only with relatedTo rarely affects scheduling.

**Confirm before filing.** Draft the issue, list candidates, wait for approval before creating in Linear. Don't file proactively to close perceived gaps; only file when the cycle needs the work.

**Projects are the layer above issues.** Naming, sizing, splitting, and ordering of Linear projects live in [`project-management.md`](project-management.md).

**Use Linear's native relations and links.** Wire design-doc URLs as Linear Link attachments (`links` field on the issue). Wire dependent-issue relationships as `blocks` / `blockedBy`. Wire informational references to other issues as `relatedTo`. Do not duplicate any of those as a markdown "References:" block in the description. The description is the spec; the relations panel and link attachments carry the pointers.

---

## Sources

- Bill Wake, INVEST criteria, *XP123*, 2003.
- Ron Jeffries, Three Cs, 2001.
- Mike Cohn, *User Stories Applied*, 2004.
- Kent Beck, *Extreme Programming Explained*, 1999.
- Simon Tatham, *How to Report Bugs Effectively*, 1999.
- Joel Spolsky, *Painless Bug Tracking*, 2000.
- Clinton Keith, *Agile Game Development with Scrum*, 2nd ed. 2020.
- Chris Solarski, *Drawing Basics and Video Game Art*, 2012.
- Hannah Nicklin, *Writing for Games*, 2022.
- Steve Ince, *Writing for Video Games*, 2006.
- Jesse Schell, *The Art of Game Design*, 3rd ed. 2019.
- Raph Koster, *A Theory of Fun*, 2004.
- Ariel Gross, *The Audio Manager's Handbook*, 2017.
- Akash Thakkar, GDC 2017 and 2019.
- Joanna Fang, GDC 2018.
