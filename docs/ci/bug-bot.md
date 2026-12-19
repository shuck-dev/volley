# Overnight bug bot

A GitHub Action works triaged bugs overnight, so each morning a bug has a root-cause comment waiting. The workflow is `.github/workflows/bug-bot.yml` and its parts live in `.github/bug-bot/`.

## What a run does

1. **Pick** (no model). From 04:00 to 06:59 London, the script takes the next eligible bug. A bug qualifies when it is in Ready or the Vault, carries the `bug` label in the `tech` group, has no assignee and no linked pull request. Highest Linear priority goes first, then oldest, with no priority last.
2. **Root-cause analysis** (read-only). The `root-cause-analyst` agent traces the bug to a file and line and says whether a headless test could reproduce it. The job summary shows the diagnosis.

The cron fires every 30 minutes from 03:00 to 06:30 UTC, which covers the window in both GMT and BST. The pick script checks the London hour itself, so the same cron serves winter and summer. `concurrency: bug-bot` stops runs overlapping.

Only dry runs work so far. The claim label, the nightly count and token ledger, the Linear comment, and the fix, replay, pull request and review stages are follow-ups.

## Running it

- **Dry run.** Run the workflow by hand from the Actions tab with `dry_run` on, which is the default. It picks a bug (name one in `issue`, or leave it blank), runs the analysis and writes the diagnosis to the job summary. It labels nothing and comments nothing. A run with `dry_run` off stops at the pick with an error.
- **Scheduled runs are dry runs, once a night.** A cache entry named for the London date marks the night as diagnosed, so later ticks stop at the pick. It stands in for the claim label until claiming lands.
- **The volley-ai ref is pinned.** Set the repository variable `BUG_BOT_VOLLEY_AI_REF` to a reviewed volley-ai commit. The job fails without it, because the hooks and the memory it checks out run inside the job.
- **Scheduled runs stay off** until the repository variable `BUG_BOT_ENABLED` is `true`. Delete the variable to stop them.

## What each job can reach

| Job | Secrets |
| - | - |
| Pick | `LINEAR_API_KEY` |
| Root-cause analysis | `CLAUDE_CODE_OAUTH_TOKEN`, in the one step that runs Claude |

The agent holds no push credential and no Linear key. Its file tools reach only the workspace and the staged folder, with `/proc`, `/sys` and `/etc` denied, and its shell is limited to `git log`, `show`, `diff` and `blame`. A preflight plants a canary and fails the job if the agent can read it back through `/proc/self/environ`.

The analysis stage does not run `./.ci/run_gut.sh`. It cannot write a test, so the suite could not confirm a reproduction, and running project code would widen what injected text can steer. The replay stage runs the suite on a clean main once the fix stage lands. Claude Code starts its commands with credentials scrubbed (`CLAUDE_CODE_SUBPROCESS_ENV_SCRUB`). The prompt carries only the issue title and description, wrapped as untrusted content with its angle brackets escaped. Comments and attachments stay out. The workflow runs on `schedule` and `workflow_dispatch` only, never on `pull_request`, as `carnival-urgent.yml` does.

## Memory, skills and hooks

The bot runs `claude -p` without `--bare`. Bare mode ignores `CLAUDE_CODE_OAUTH_TOKEN` and does not run hooks passed with `--settings`, and the bot needs both. The short start comes from other settings instead: `--setting-sources user` (an empty source on a runner), `--strict-mcp-config`, `ENABLE_CLAUDEAI_MCP_SERVERS=false`, and `CLAUDE_CODE_DISABLE_CLAUDE_MDS` and `CLAUDE_CODE_DISABLE_AUTO_MEMORY` set to `1`. The checkout holds no `.claude` folder, so nothing is discovered.

`stage.py` copies only what the bot may read into one folder, passed with `--add-dir`: the skills `commits`, `pr`, `code-style`, `code-comments`, `test`, `godot-reference` and `untrusted-content`, the trunks `trunk_volley`, `trunk_dev_cycle` and `trunk_docs`, and `ai/godot-quirks.md`. The agents `root-cause-analyst`, `integration-scenario-author` and `verifier` go in as `--agents` JSON. Paths under `/home/josh/gamedev/volley-ai/` in them are rewritten to the folder. The letters and the relational trunk stay unmounted, and the full volley-ai checkout moves out of the workspace before the agent runs, so only the hooks reach it.

The prompt carries a memory index, the mounted tree and one line per trunk, and tells the bot to open a node only when the work touches it. The index is about 8.6 KB, roughly 2,000 tokens. A local run spent about 14,000 tokens on its first turn, and the job summary shows the runner's figure.

| Hook | Decision | Why |
| - | - | - |
| `git-guards.py`, with `command-rules.py` | Keep | Denies push to main, force and rebase, and gates deletes. Its list of local repos never matches on a runner, so every push to main is gated. |
| `em-dash.py` | Keep | Catches an em dash in a commit message or body. |
| `runner-pipe-guard.py` | Keep | Denies a piped project runner. |
| `injection-guard.py` | Keep | Flags injected text in web results. The bot has no web tools yet, so this is a guard for later. |
| `caps.py`, `cycle-capacity.py`, `issue-rule-gate.sh`, `linear-issue.py` | Drop | They guard Linear and review bodies, and the bot has no Linear or review tools. |
| `battle-check.py`, `battle-reminder.py`, `approve-cleanup.sh` | Drop | Built for a dispatcher. `battle-check.py` would loop a headless run. |
| `pr-skill-gate.sh`, `code-style-skill-gate.sh` | Replace | The skills load through `--add-dir`, so no gate is needed. |
| `sleep-guard.py`, `limit-cause-reminder.sh`, `review-verdict-guard.sh`, `memory-scan-gate.sh` | Drop | Interactive nudges and a gate on the review workflow. |

A hook that is missing or broken fails open inside Claude Code. The preflight step runs each kept hook once with a known-bad input and fails the job unless it blocks, and it fails for any hook in `settings.json` that has no known-bad case.

The workflow pins Claude Code to a version past v2.1.217, where `--max-budget-usd` is enforced. The dollar figure is a client-side estimate, and whether an OAuth login enforces it is unconfirmed, so `--max-turns` backs it up and each run records its token usage.
