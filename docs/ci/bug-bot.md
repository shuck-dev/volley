# Overnight bug bot

A GitHub Action diagnoses a triaged bug, so a root-cause analysis is waiting for review. The workflow is `.github/workflows/bug-bot.yml` and its parts live in `.github/bug-bot/`.

## What a run does

1. **Pick** (no model). The script takes the next eligible bug: in Ready or the Vault, with the `bug` label in the `tech` group, no assignee and no linked pull request. Highest Linear priority goes first, then oldest, with no priority last.
2. **Root-cause analysis** (read-only). The `root-cause-analyst` agent traces the bug to a file and line and says whether a headless test could reproduce it. The job summary shows the diagnosis.

## Running it

Run the workflow by hand from the Actions tab with `dry_run` on, which is the default. Name a bug in `issue`, or leave it blank. It labels nothing and comments nothing, and a run with `dry_run` off stops at the pick with an error.

Set the repository variable `BUG_BOT_VOLLEY_AI_REF` to a reviewed 40-character volley-ai commit sha first. The job fails without one, because the skills and agents it stages come from that checkout.

The schedule, the claim label, the nightly count and token cap, the Linear comment, and the fix, replay, pull request and review stages come next.

## What the agent can reach

Only the pick holds `LINEAR_API_KEY`, and only the Claude steps hold `CLAUDE_CODE_OAUTH_TOKEN`. The agent has no push credential and no Linear key. The workflow runs on `workflow_dispatch` only, never on `pull_request`, as `carnival-urgent.yml` does.

Its file tools reach only the workspace and the staged folder, with `/proc`, `/sys` and `/etc` denied, and it has no shell. It reads source with Read, Grep and Glob, and history can return in a sandboxed stage later. The full volley-ai checkout moves out of the workspace before the agent runs. A preflight plants a canary and fails the job if the agent can read it back through `/proc/self/environ`. Claude Code also scrubs credentials from any subprocess it starts. The prompt carries only the issue title and description, wrapped as untrusted content. Comments and attachments stay out. The stage does not run `./.ci/run_gut.sh`. It cannot write a test, so the suite could not confirm a reproduction, and running project code would widen what injected text can steer. The replay stage runs the suite once the fix stage lands.

## Memory, skills and hooks

The bot runs `claude -p` without `--bare`, because bare mode ignores `CLAUDE_CODE_OAUTH_TOKEN` and does not run hooks passed with `--settings`. The short start comes from `--setting-sources user`, `--strict-mcp-config`, and the `CLAUDE_CODE_DISABLE_CLAUDE_MDS` and `CLAUDE_CODE_DISABLE_AUTO_MEMORY` settings.

`stage.py` copies only what the bot may read into one folder, passed with `--add-dir`: seven skills, the trunks `trunk_volley`, `trunk_dev_cycle` and `trunk_docs`, and `ai/godot-quirks.md`. Three agents go in as `--agents` JSON. The prompt holds an index of the mounted tree, about 2,000 tokens, and tells the bot to open a node only when the work touches it. A local first turn cost about 14,000 tokens, and the job summary shows the runner's figure.

| Hook | Decision | Why |
| - | - | - |
| `git-guards.py`, `em-dash.py`, `runner-pipe-guard.py`, `injection-guard.py` | Keep | The guards on pushes, deletes, prose, piped runners and injected web text. |
| `caps.py`, `cycle-capacity.py`, `issue-rule-gate.sh`, `linear-issue.py` | Drop | They guard Linear bodies, and the bot has no Linear tools. |
| `battle-check.py`, `battle-reminder.py`, `approve-cleanup.sh`, `sleep-guard.py`, `limit-cause-reminder.sh`, `review-verdict-guard.sh`, `memory-scan-gate.sh` | Drop | Built for an interactive dispatcher. `battle-check.py` would loop a headless run. |
| `pr-skill-gate.sh`, `code-style-skill-gate.sh` | Replace | The skills load through `--add-dir`. |

A broken hook fails open inside Claude Code, so a preflight runs each kept hook on a known-bad input and fails the job unless it blocks. It also fails if `settings.json` holds no hooks.

The workflow pins Claude Code to a version past v2.1.217, where `--max-budget-usd` is enforced. The dollar figure is a client-side estimate and whether an OAuth login enforces it is unconfirmed, so `--max-turns` backs it up.
