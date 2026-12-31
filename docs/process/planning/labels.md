# Labels

Every issue carries one intent label that names its kind of work. Labels drive issue shape (see [Issue Writing](issue-writing.md)) and branch naming (see [Contributing](../../../CONTRIBUTING.md)); the branch prefix follows the label.

## Taxonomy

The label set is trimmed to the intents in real use. Each group still exists in Linear under its name; some now hold a single leaf or none.

| Kind of work | Labels                               |
| ------------ | ------------------------------------ |
| **tech**     | `spike`, `feature`, `bug`, `refactor` |
| **art**      | `concept`, `asset`                   |
| **audio**    | `sfx`                                |
| **writing**  | `narrative`                          |
| **design**   | `spec`                               |

Anyone can pick up an issue in any group.

Pick the label whose kind of work and intent best match the work.

---

## Labels in detail

### Tech

- **`spike`**: explore a technical unknown to inform an implementation choice. Timeboxed investigation producing a written recommendation.
- **`feature`**: build new capability into the game.
- **`bug`**: restore intended behaviour where the system has drifted.
- **`refactor`**: improve the shape of existing code without changing what the player gets.

### Art

- **`concept`**: explore a visual direction before committing to production. Output: concept work, options, a decision.
- **`asset`**: produce a finalised visual element for game integration. Done when integrated in-engine.

### Audio

- **`sfx`**: add or change a sound effect in the game.

### Writing

- **`narrative`**: author narrative docs, character profiles, outlines, lore.

### Design

- **`spec`**: spec out how a feature should work, working an open design question toward a realised idea.

---

## Choosing the right label

1. **Which kind of work is it?** Tech, art, audio, writing, design.
2. **What kind of output?**
   - `spec` if the answer to an open design question is not yet known.
   - `feature`, `asset`, `sfx`, or `narrative` if the output is a concrete deliverable.
   - `bug` if the system has drifted from intended behaviour.
   - `spike` for a timeboxed technical investigation.
3. The label is the intersection.

When in doubt between `spike` and `feature`: is there a committed output (feature) or an open question (spike)? Between `spec` and `feature`: is the work answering how something should behave (spec) or building it (feature)?

---

## `good first issue`

Applied by contributors themselves to issues that turned out to be approachable for newcomers. Not a replacement for the intent label; sits alongside it.

---

## Branch prefixes

The intent label is also the branch prefix:

```
<intent>/<gh-issue>-<short-description>
```

Examples:

- `feature/123-timeout-and-equip`
- `bug/124-ball-stuck-on-serve`
- `refactor/128-one-ball-price`
- `asset/125-main-character-walk-cycle`
- `spike/126-cross-window-drag-drop`
- `spec/127-serve-window-shape`

Name the branch from the issue's intent label and its number on GitHub.

---

## PR workflow labels

Separate from intent labels, a small set of GitHub labels are applied automatically to **pull requests** by the CI and review tooling. They describe the PR's state at a glance in the repo's PR list.

### Bot approval label

`zaphod-approved` is informational and never required, unlike the retired `zaphod-approved` gate (#773), which a merge waited on. This one is derived: present exactly when `volley-reviewer[bot]`'s latest verdict on the PR is an approval of the current head commit. `.github/scripts/sync_bot_approved_label.py` sets it, from `bot-review.yml` after every bot review and from `bot-approved-label.yml` on a push, a reopen, a review dismissal, a draft/ready transition, or a hand edit of the label, so an edit by anyone else is reverted. `bot-withdraw-approval.yml` dismisses the bot's approvals and takes the label off when a PR goes back to draft, or when the merge queue removes it for failed checks. It is not a release label, so it never reaches the release notes.

### Release note labels

The release labeler (`.github/release-drafter.yml`) sets a label on each PR from its title type. The release draft groups merged PRs by that label. Three of the labels are PR labels set from the title, not issue intent labels or branch prefixes:

- **`perf`**: title type `perf`. Grouped under Tuning with `tune`.
- **`docs`**: title type `docs`. Grouped under Under the hood.
- **`maintenance`**: title types `ci`, `build`, `chore`, `style` and `test`. Grouped under Under the hood.

The intent labels that also map from a title type (`feature`, `bug`, `refactor`, `tune`, `asset`, `narrative`, `sfx`) are described above.

A PR lands in the first matching category only. Release categories, in order: Breaking Changes, Features, Tuning (`tune`, `perf`), Fixes, Assets (`asset`, `narrative`, `sfx`), Under the hood (`refactor`, `docs`, `maintenance`).

The categories also set the draft's version. A Breaking Changes or Features PR raises the minor version, and any other PR raises the patch version. The maintainer sets a major version by hand at publish.

### AI review state

The reviewer verdict is not a label. Specialist reviewers from `.claude/agents/` post inline findings. They report their verdict to the organiser. The organiser posts one bot synthesis review each round under `volley-reviewer[bot]` via `.github/workflows/bot-review.yml`: an approval on a clean pass, request-changes if any reviewer blocked. That review is an advisory signal, not a merge decision. A branch that conflicts with `main` gets a bot request-changes noting the conflict, not a label.

> **About the name.** "Zaphod" is the pan-galactic president from *The Hitchhiker's Guide to the Galaxy*: a two-headed alien whose extra head was added "to do all the lying, swearing and lounging about." The `zaphod-*` family now collects the bot-applied labels (the dependency bumps and the derived `zaphod-approved`) under one multi-headed figure. The leading `z` is also a sort hack: GitHub's label picker uses the Unicode Collation Algorithm, which treats most punctuation and emoji as primary-ignorable, so the only reliable way to push a label to the bottom of the picker is a text prefix that sorts late alphabetically. `z*` does that; `zaphod-*` happens to do that AND name the labels.

### Merge gate

The required status checks are `Tests` and `Lint`. The maintainer reviews and merges by hand (Merge when ready); that manual merge is the approval. The agent reviewer verdict (the bot synthesis review) is attribution, not a required check. GitHub's native merge queue tests each PR against the latest `main` before it merges.

### Dependency updates

- **`zaphod-dep`**: the PR updates a third-party package. Applied by Dependabot.
- **`zaphod-dep-action`**: the dependency is a GitHub Action.
- **`zaphod-dep-pip`**: the dependency is a Python package from `requirements-dev.txt`.

Pinned in `.github/dependabot.yml` per ecosystem. The `zaphod-` prefix groups every bot-applied label together at the bottom of the picker, Dependabot is treated as another head of the same Zaphod that runs AI review.
