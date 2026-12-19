# Overnight bug bot

A GitHub Action works triaged bugs overnight, so each morning a bug has a root-cause comment waiting. The workflow is `.github/workflows/bug-bot.yml` and its parts live in `.github/bug-bot/`.

## What a run does

1. **Pick** (no model). From 04:00 to 07:59 London, the script takes the next eligible bug. A bug qualifies when it is in Ready or the Vault, carries the `bug` label in the `tech` group, has no assignee and no linked pull request, and has no `bot-triaged` label. Highest Linear priority goes first, then oldest, with no priority last.
2. **Root-cause analysis** (read-only). The `root-cause-analyst` agent traces the bug to a file and line and says whether a headless test could reproduce it. The job summary shows the diagnosis.

The cron fires every 30 minutes from 03:00 to 07:30 UTC. The pick script checks the London hour itself, so the same cron serves winter and summer. `concurrency: bug-bot` stops runs overlapping.

Only dry runs work so far. The claim label, the nightly count and token ledger, the Linear comment, and the fix, replay, pull request and review stages are follow-ups.

## Running it

- **Dry run.** Run the workflow by hand from the Actions tab with `dry_run` on, which is the default. It picks a bug (name one in `issue`, or leave it blank), runs the analysis and writes the diagnosis to the job summary. It labels nothing and comments nothing. A run with `dry_run` off stops at the pick with an error.
- **Scheduled runs stay off** until the repository variable `BUG_BOT_ENABLED` is `true`. Delete the variable to stop them.
- **Tuning.** The caps are `env` values at the top of the workflow: `ROOT_CAUSE_MAX_TURNS` and `ROOT_CAUSE_MAX_BUDGET_USD`. The first dry run sets the real numbers.

## What each job can reach

| Job | Secrets |
| - | - |
| Pick | `LINEAR_API_KEY` |
| Root-cause analysis | `CLAUDE_CODE_OAUTH_TOKEN`, in the one step that runs Claude |

The agent holds no push credential and no Linear key. Claude Code starts its commands with credentials scrubbed (`CLAUDE_CODE_SUBPROCESS_ENV_SCRUB`). The prompt carries only the issue title and description, wrapped as untrusted content with its angle brackets escaped. Comments and attachments stay out.

## Memory, skills and hooks

The bot runs `claude -p` without `--bare`. Bare mode ignores `CLAUDE_CODE_OAUTH_TOKEN` and does not run hooks passed with `--settings`, and the bot needs both. The short start comes from other settings instead: `--setting-sources user` (an empty source on a runner), `--strict-mcp-config`, `ENABLE_CLAUDEAI_MCP_SERVERS=false`, and `CLAUDE_CODE_DISABLE_CLAUDE_MDS` and `CLAUDE_CODE_DISABLE_AUTO_MEMORY` set to `1`. The checkout holds no `.claude` folder, so nothing is discovered.

`stage.py` copies only what the bot may read into one folder, passed with `--add-dir`: the skills `commits`, `pr`, `code-style`, `code-comments`, `test`, `godot-reference` and `untrusted-content`, the trunks `trunk_volley`, `trunk_dev_cycle` and `trunk_docs`, and `ai/godot-quirks.md`. The agents `root-cause-analyst`, `integration-scenario-author` and `verifier` go in as `--agents` JSON. Paths under `/home/josh/gamedev/volley-ai/` in them are rewritten to the folder. The letters and the relational trunk stay unmounted.

The prompt carries a memory index, the mounted tree and one line per trunk, and tells the bot to open a node only when the work touches it. The index is about 8.6 KB, roughly 2,000 tokens. Each run's `run.json` records the first turn's usage as `first_turn_usage`, so the real startup cost reads off the first dry run.

| Hook | Decision | Why |
| - | - | - |
| `git-guards.py`, with `command-rules.py` | Keep | Denies push to main, force and rebase, and gates deletes. Its list of local repos never matches on a runner, so every push to main is gated. |
| `em-dash.py` | Keep | The write-time prose check. |
| `runner-pipe-guard.py` | Keep | Denies a piped project runner. |
| `injection-guard.py` | Keep | Flags injected text in web results. The bot has no web tools yet, so this is a guard for later. |
| `caps.py` | Drop | Caps Linear and review bodies, and the bot has no Linear or review tools. |
| `battle-check.py`, `battle-reminder.py`, `approve-cleanup.sh` | Drop | Built for a dispatcher. `battle-check.py` would loop a headless run. |
| `cycle-capacity.py`, `issue-rule-gate.sh`, `linear-issue.py` | Drop | Guard Linear issue saves, which the bot never makes. |
| `pr-skill-gate.sh`, `code-style-skill-gate.sh` | Replace | The skills load through `--add-dir`, so no gate is needed. |
| `sleep-guard.py`, `limit-cause-reminder.sh`, `review-verdict-guard.sh`, `memory-scan-gate.sh` | Drop | Interactive nudges and a gate on the review workflow. |

A hook that is missing or broken fails open inside Claude Code. The preflight step runs each kept hook once with a known-bad input and fails the job unless it blocks, and it fails for any hook in `settings.json` that has no known-bad case.

The workflow pins Claude Code to a version past v2.1.217, where `--max-budget-usd` is enforced. The dollar figure is a client-side estimate, and whether an OAuth login enforces it is unconfirmed, so `--max-turns` backs it up and each run records its token usage.

## Secrets

The workflow reads `CLAUDE_CODE_OAUTH_TOKEN` and `LINEAR_API_KEY`, both already in the repository. It runs on `schedule` and `workflow_dispatch` only, never on `pull_request`, as `carnival-urgent.yml` does.
