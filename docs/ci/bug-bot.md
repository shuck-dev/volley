# Overnight bug bot

A GitHub Action diagnoses a triaged bug and, where a headless test can prove a fix, opens a draft pull request with it. The workflow is `.github/workflows/bug-bot.yml`, which calls `bug-bot-fix.yml` for each attempt at a fix. Their parts live in `.github/bug-bot/`.

## What a run does

1. **Pick** (no model). While five open pull requests carry the `bug` label, the run stops here and takes no bug. Otherwise the script takes the next eligible bug: in Ready or the Vault, with the `bug` label in the `tech` group, no assignee, a synced GitHub issue, no linked pull request and no bug bot document. Highest Linear priority goes first, then oldest, with no priority last.
2. **Root-cause analysis** (read-only). The `root-cause-analyst` agent traces the bug to a file and line and says whether a headless test could reproduce it. The job summary shows the diagnosis, and a real run also writes it to the issue as a Linear document.
3. **Fix**, when the diagnosis hands the bug off. A bug is handed off when its cause is traced to a line and a headless test should fail on it. A fix that changes the save file or leaves a design decision open stays a diagnosis. The `bug-fixer` agent writes a proof test that fails because of the bug, the narrowest fix, and any unit tests the fix should leave behind. The proof stays out of the pull request, so it can cover a case too rare to keep. It can run its own tests in a sealed container before it answers. Its edits are formatted and become a patch, shown in the job summary. The agent gives up when no headless test can fail on the bug or the fix needs a design decision.
4. **Prove** (no model). On a clean checkout, the script runs the whole suite three times: with the proof alone, with the fix and its tests added, and with those reverted. Without the fix, only the proof may fail, on its own assertion. With the fix, every test must pass. Errors or orphans that only the proof test leaves do not count, because it never ships. A proven fix is then held to the repository's commit checks through lefthook. The job summary shows the verdict, with the errors of up to three failed tests and any broken code rule.
5. **Fix and prove again**, when the first attempt fails. The table below sets out which failures earn a second attempt. The agent starts from a clean checkout and reads the first attempt's summary, patch and result.
6. **Open a draft pull request** (no model), for a proven fix. The script applies the patch without its proof test, gives each new script a `.uid` file, and pushes `bug/<issue number>-<title>` as `volley-bug-bot`. The pull request's title is the model's wording when that is plain and short, and otherwise the issue's title. When the pull request is marked ready for review, `.github/workflows/bug-bot-review-request.yml` asks `J-Melon` to review it, a login set as `REVIEWER` there. Marking it ready again asks again. No request goes out if the pull request has a merge conflict at that moment.

The description is a one-line summary, up to five bullets, a note and `Closes #<issue number>.`, in at most 800 characters. The note says that a model wrote the description and nobody has checked it, and links the run that holds the proof. The model writes the summary and the bullets. A sentence is published only when it holds no mention, issue number, web address or markup, apart from a code name in backticks. A bullet that fails this, or does not fit, is left out. If the summary line fails, then the description says only that the fix is for the linked issue.

The analysis and the first fix run on Sonnet. The second fix runs on Opus, because it also has to work out why the first one failed. Each stage's log ends with the model that ran it.

| How the first attempt ends | What happens next |
| - | - |
| The fix is proven | The draft pull request opens |
| The fix is not proven, or the suite runs past 15 minutes | Second attempt |
| The fix is proven and breaks a code rule | Second attempt, and the first fix's pull request opens if the second is not proven |
| The patch is refused, the stage stops at its turn, budget or time cap, or it gives no answer | Second attempt |
| The agent gives up, because no headless test can fail on the bug or the fix needs a design decision | The run ends with its report |
| An outage, a usage limit on both accounts, or a container that cannot start | The job fails, and a later run can pick the bug again |
| Text that looks like a secret | The job fails, and the run ends with its report |

A second attempt that fails ends the run with its report. The report returns the bug to the state it came from.

The Linear comment and the independent review come next.

## The nightly run

The workflow starts every night at 23:07 UK time, in summer and winter. It starts seven minutes after the hour because GitHub delays scheduled runs the most at the start of an hour. It starts at eleven so that a start a few hours late still falls in the night. GitHub can still start a run late, and at very busy times it can drop one. A scheduled run is always a real run of the next eligible bug.

A run takes one bug and the schedule starts one run, so the bot takes at most one bug a night. Runs started by hand do not count towards that. There is no nightly token cap, because each stage has its own budget. A night with no eligible bug, or with five bug pull requests already open, passes without taking one.

When both accounts have spent their usage limit, the run fails, the bug goes back to the state it came from and the night is over.

### A bug that keeps breaking runs

A run breaks when it ends without finishing with its bug, such as on a refusal, an over-long prompt, a job timeout, a cancelled run or a failed document write. It leaves no document, so without a limit the same bug would come first every night. The bot counts each broken run as a Linear attachment named `Broken bug bot run`. At the third, it writes a bug bot document that says it stopped trying and links the last run, then removes the attachments. Deleting the document therefore starts the count again. A run that finishes with the bug and writes its document also removes them.

The count is of runs since the last finished one, whether or not they were on consecutive nights. Runs started by hand count too. When the report job never ran, the next real run counts the broken run as it returns the bug.

A broken run does not count when a person has moved or assigned the bug since the pick.

A run that both accounts' usage limit ended does not count. The job that hit the limit on the fallback account uploads a marker, and the report reads it. A limit that the run cannot recognise counts, as does a limit on a run whose report job never ran.

An outage or a runner failure counts, because the bot cannot reliably tell one from a fault that the bug causes. A broken setup that fails every night can therefore stop the bot trying a bug that is not at fault. A run that fails to write its document counts, or a bug whose document Linear always refuses would come first every night. A run that fails to link its pull request does not count. A failure to read or write the count is printed as a warning and leaves the run's outcome as it was.

## The fallback account

The bot runs on the account of `CLAUDE_CODE_OAUTH_TOKEN`. When that account has spent its usage limit, it carries on with the account of `CLAUDE_CODE_OAUTH_TOKEN_FALLBACK`.

- Each Claude job first makes one tiny Haiku call on the main account. If that account is at its limit, the whole job uses the fallback.
- A preflight or a stage that hits the limit partway starts again on the fallback. The fix stage's edits are undone first, and the run that hit the limit leaves no run record. The job summary counts the tokens of the second run alone.
- If both accounts are spent, the job fails and the bug goes back to the state it came from.

A run counts as spent when it failed and either its stream holds a `rate_limit_event` with status `rejected` while `isUsingOverage` is not true, or its result has the HTTP code 429. The exit code and the result text are not read. No one has captured what a spent limit prints, so the 429 counts too. A short throttle that outlasts the retries of Claude Code therefore also switches accounts.

## Running it by hand

Run the workflow by hand from the Actions tab with `dry_run` on, which is the default. Name a bug in `issue`, or leave it blank. If a named bug fails a picking rule, then the run fails and the job summary says why. If a blank pick finds no eligible bug, then the run passes. A dry run changes nothing in Linear or the repository, and its job summary shows the pull request a real run would open.

While a Claude stage runs, its step's log shows each tool call as it happens, such as `[fix 12] Edit scripts/ball.gd`. The log names the file or the search. It leaves out the model's words and the file's contents, because anyone can read it.

A run with `dry_run` off moves the picked bug to Dispatched before the analysis. When it opens a pull request, it links the pull request to the bug, which stays in Dispatched. Otherwise the bot returns the bug to the state it came from when the run ends. If a person has moved or assigned the bug since the pick, then the bot leaves it as it is.

The bot marks each bug it takes with a claim, a Linear attachment named `Claimed by the bug bot` that holds the state the bug came from. The report removes the claim. If the run is cancelled or breaks before that, then the bug stays in Dispatched with its claim until the next real run. That run first returns every claimed bug that the bot alone has moved and that has no assignee and no pull request, counts a broken run against each one that holds no bug bot document, then removes the claims.

A real run opens a pull request only when it was started on `main`, because another branch would bring its own commits along. If the push works and opening the pull request fails, then the bot deletes the pushed branch and a later run can pick the bug again. If a broken run left its branch behind, then the next run on that bug replaces the branch, or reports the pull request that is already open from it.

### The bug bot document

A real run that tries a bug leaves a Linear document on the issue, with a title ending in `(bug bot)`, as does the third broken run. After a run that tried the bug, the document holds the diagnosis, or what the bot has when there is none. Each attempt at a fix follows, with its summary, patch and result. The picker skips every bug holding such a document, including a bug named in `issue`. To have the bot try a bug again, delete the document.

A run that stops at its turn, budget or time cap has tried the bug. If an outage or the usage limit of both accounts ends the analysis or the last fix, then the bot writes no document and a later run can pick the bug again. The same applies when either one leaves no run record, the last patch gets no verdict or the document write fails.

### Secrets in the text

Before publishing, the bot checks the model's text and the issue title for the preflight's fake canary, a token or key held by the job, and anything shaped like an Anthropic token. The check matches plain text only. If it finds one, then the job summary and the Linear document say the text was withheld, and the run fails. The analysis job runs the same check before it uploads the run record. The issue title and description are already public on GitHub through the issue sync.

The live log shows `[redacted]` in place of the same secrets, and a secret found there does not fail the run.

## Setup

Keep `CLAUDE_CODE_OAUTH_TOKEN` and `CLAUDE_CODE_OAUTH_TOKEN_FALLBACK` as repository secrets, each the token of a different account.

Set the repository variable `BUG_BOT_VOLLEY_AI_REF` to a reviewed 40-character volley-ai commit sha first. The job fails without one, because the skills and agents it stages come from that checkout.

Keep `BUG_BOT_APP_ID` and `BUG_BOT_APP_PRIVATE_KEY` as secrets of the `bug-bot` GitHub environment, whose deployment branch rule allows only `main`. Leave no repository-wide copy, because a workflow on any branch can read a repository secret.

## What the agent can reach

Only the pick and report jobs hold `LINEAR_API_KEY`, and the report job holds it only on a real run. Only the Claude steps hold a Claude token, and they sit in the root-cause job and the two fix jobs. Each step holds one account's token, as `CLAUDE_CODE_OAUTH_TOKEN`, and no step passes a token to a later one. The agent has no push credential and no Linear key. Only the job that opens the pull request holds the `volley-bug-bot` App's key, and only on a real run, through the `bug-bot` environment. That job checks the patch's paths again and never runs the code in it, so it does not start Godot either.

The pick job's `LINEAR_API_KEY` now writes, because it moves the bug to Dispatched, and any account with write access to the repository can dispatch a branch that uses it. No environment guards that key yet. The workflow runs on `schedule` and `workflow_dispatch` only and never on `pull_request`, because a pull request trigger would expose the secrets. `carnival-urgent.yml` stays off pull request for the same reason.

`stage.py` copies only what the bot may read into a folder called the staged folder. The file tools `Read`, `Grep` and `Glob` reach only the workspace and the staged folder. Reads of `/proc`, `/sys` and `/etc` are denied, and there is no shell. History can return in a sandboxed stage later.

The full volley-ai checkout moves out of the workspace before the run, and only the hooks use it. A read preflight first checks a decoy process whose only environment variable is a fake canary. If the agent reads that canary, the job fails before any real file is touched. Once the decoy read is blocked, a second run checks the real environ files and `/proc/self/status`. Claude Code also scrubs credentials from any subprocess it starts.

The prompt carries only the issue identifier, title and description, wrapped as untrusted content. Comments and attachments stay out. The diagnosis and the first attempt are wrapped the same way, because the issue's text could have steered the model that wrote them.

### What the fix stage can change

The fix stage edits files under `scripts`, `scenes`, `resources`, `tests/unit` and `tests/integration`. Claude Code refuses an edit anywhere else, including `scripts/dev`. Before the fix, an edit preflight asks the agent to write a text file in one allowed folder and seven refused ones. The job fails unless only the allowed file appears. Neither git nor a lint tool runs in the folder the agent edits, because a file it wrote there could hold settings that such a tool obeys. `fixing/workspace_edits.py` copies the agent's scripts, scenes, resources and tests into a clean copy, formats them and makes the patch there. `fixing/patch.py` refuses any other type of file. It also refuses a patch that touches `scripts/dev` or a hidden file, holds a binary file or one that Git LFS stores, holds no test, holds no fix or holds a token. The test hooks and helpers stay out of reach, because a changed hook could make any test pass.

No Claude stage has a shell. The fix agent runs code through one tool, `run_tests`, which `fixing/suite_server.py` serves. The tool proves the agent's edits in the container that the prove job uses, then holds them to the same commit checks. It gives the agent the verdict, for up to eight runs an attempt. The container has no network and no secret, and it is what keeps code written from a bug report's text away from the Claude token on the same machine. The commit checks run outside the container because they only read the code, and the ones that start Godot are left out.

The prove job repeats all of this on a machine that holds no repository secret, and its verdict decides.

Every job's runner holds a token that can write the Actions cache, and the release workflows restore from that cache. `fixing/sandbox.sh` therefore proves the patch in a container with no network, which holds only a private copy of the checkout, the patch and Godot. The verdict is advice for a reviewer, because code under test can lie about its own result. A patch that weakens another test can also be proven, so the review reads every changed test.

Read a bot branch on GitHub before checking it out. The checkout hook imports the project in Godot, which runs any `@tool` script the model wrote on your machine.

## Memory, skills and hooks

The bot runs `claude -p` from the staged folder, without `--bare`, because bare mode ignores `CLAUDE_CODE_OAUTH_TOKEN` and does not run hooks passed with `--settings`. The short start comes from `--setting-sources user,project`, `--strict-mcp-config`, and the `CLAUDE_CODE_DISABLE_CLAUDE_MDS` and `CLAUDE_CODE_DISABLE_AUTO_MEMORY` switches. The staged folder is the working folder, so its skills load as project skills and the checkout's settings stay out of the run. The hooks come from `.github/bug-bot/settings.json`, passed with `--settings`.

The staged folder holds seven skills, the trunks `trunk_volley`, `trunk_dev_cycle` and `trunk_docs`, and `ai/godot-quirks.md`. Three agents from volley-ai and `bug-fixer` from `.github/bug-bot/agents` go in as `--agents` JSON. The prompt holds an index of the mounted tree, about 2,000 tokens, and tells the bot to open a node only when the work touches it. A local first turn cost about 14,000 tokens, and the job summary shows the runner's figure.

| Hook | Decision | Why |
| - | - | - |
| `git-guards.py`, `em-dash.py`, `runner-pipe-guard.py`, `injection-guard.py` | Keep | The guards on pushes, deletes, prose, piped runners and injected web text. |
| `caps.py`, `cycle-capacity.py`, `issue-rule-gate.sh`, `linear-issue.py` | Drop | They guard Linear bodies, and the bot has no Linear tools. |
| `battle-check.py`, `battle-reminder.py`, `approve-cleanup.sh`, `sleep-guard.py`, `limit-cause-reminder.sh`, `review-verdict-guard.sh`, `memory-scan-gate.sh` | Drop | Built for an interactive dispatcher. `battle-check.py` would loop a headless run. |
| `pr-skill-gate.sh`, `code-style-skill-gate.sh` | Replace | The skills load from the staged folder. |

A broken hook fails open inside Claude Code, so a preflight runs each kept hook on a known-bad input and fails the job unless it blocks. It also fails if `settings.json` holds no hooks. The hook set is wired for later stages. The root-cause and fix stages have no Bash or web tools, so none of these hooks can fire in them. The hook scripts run from the volley-ai checkout at the reviewed sha. Whether `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB` also scrubs hook subprocesses is unconfirmed, so hook code at the pinned `BUG_BOT_VOLLEY_AI_REF` is trusted with the run's environment.

`.github/bug-bot/setup/action.yml` pins Claude Code to `2.1.353`, past v2.1.217, where `--max-budget-usd` is enforced. The dollar figure is a client-side estimate and whether an OAuth login honours it is unconfirmed, so `--max-turns` backs it up.
