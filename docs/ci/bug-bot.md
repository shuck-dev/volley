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

Only the pick holds `LINEAR_API_KEY`, and only the Claude steps hold `CLAUDE_CODE_OAUTH_TOKEN`. The agent has no push credential and no Linear key. The workflow runs on `workflow_dispatch` only and never on `pull_request`, because a pull request trigger would expose the secrets. `carnival-urgent.yml` stays off pull request for the same reason.

`stage.py` copies only what the bot may read into a folder called the staged folder. It holds seven skills and `ai/godot-quirks.md`, and three agents go in as `--agents` JSON. The file tools `Read`, `Grep` and `Glob` reach only the workspace and the staged folder. Reads of `/proc`, `/sys` and `/etc` are denied, and there is no shell. History can return in a sandboxed stage later.

The full volley-ai checkout moves out of the workspace before the run, and Claude Code scrubs credentials from any subprocess it starts. The read-permission preflight that proves the agent cannot read environment files is deferred to the next change, tracked on #1710. Do not dispatch this workflow until that change lands.

The prompt carries only the issue identifier, title and description, wrapped as untrusted content. Comments and attachments stay out.

The stage does not run `./.ci/run_gut.sh`. It cannot write a test, so the suite could not confirm a reproduction. Running project code would widen what injected text can steer. The replay stage runs the suite once the fix stage lands.

## Memory and skills

The bot runs `claude -p` from the staged folder, without `--bare`, because bare mode ignores `CLAUDE_CODE_OAUTH_TOKEN`. The short start comes from `--setting-sources user,project`, `--strict-mcp-config`, and the `CLAUDE_CODE_DISABLE_CLAUDE_MDS` and `CLAUDE_CODE_DISABLE_AUTO_MEMORY` switches. The staged folder is the working folder, so its skills load as project skills and the checkout's settings stay out of the run.

The memory forest comes next, with an index in the prompt that opens a node only when the work touches it. The job summary shows the runner's token figures. The guard hooks and their preflight come next, ahead of any stage that writes. This stage has no shell, so a Bash hook has nothing to block here.

The workflow pins Claude Code to `2.1.353`, past v2.1.217, where `--max-budget-usd` is enforced. The dollar figure is a client-side estimate and whether an OAuth login honours it is unconfirmed, so `--max-turns` backs it up.
