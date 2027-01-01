# Testing Guidelines

This project uses [GUT 9.x](https://github.com/bitwes/Gut) for testing, run via `godot --headless`.

## Structure

```
tests/
├── unit/           # Pure-logic tests: no Node, no scene tree, no stub
├── integration/    # Core-loop tests driven through simulated user input
├── node/           # Real logic that needs nodes or physics to run, with no player flow
└── smoke/          # Checks that load the project's scenes and fail on broken setup
```

## Principles

### Node tests hold logic that needs the scene tree but has no player flow

`tests/node/` holds tests of real logic that needs nodes or physics to run and has no player flow to drive it. `test_goop_ball.gd` is the example: a split goop merges into the goop it touches through a physics contact, and no player action triggers that. Unit tests stay pure logic.

### Unit tests are pure logic only

A unit test exercises a function or a `RefCounted`/static class in isolation: math, save-dict round-trips, state-machine transition tables, parsing. No `Node`, no `add_child_autofree()`, no scene tree, no stub, no signal wiring. If the behaviour under test needs a node in the tree to mean anything, it isn't a unit test, it belongs in `tests/integration/` (see below) or it isn't worth automating.

Node-based tests found few real regressions relative to their maintenance cost: they broke on refactors that didn't change behaviour, and needed constant stub upkeep. The trade favours fewer, sturdier tests over broad node-wiring coverage.


### Integration tests drive core loops through simulated user input

An integration test exercises a real player-facing loop (drag a ball, press a paddle key, load a save) by simulating the actual input the player produces, sent through `Input` with `InputTestHelpers`: `press_at`, `release_at`, `drag` and `drag_ball` for the mouse, `press_key`, `release_key` and `hold_key` for the keyboard. The act step is always real input. Arranging the starting state directly (a ball put in play, a ball in the Kit) is fine.

Build these around a real scene (or the smallest slice of one that reproduces the loop).

### Test observable outcomes, not internal state

Don't access private variables (`_streak`, `_volley_count`). Test what the player or other systems can observe:


### New code reads autoloads directly

Nodes call autoloads by name (`EconomyManager.get_soul_balance()`), with no field holding the autoload, no fallback for when nothing injected one, and no `configure()` method to pass it in. A test that needs clean manager state clears the autoload, as below.

### Name a test by what it tests

The function name is the whole title GUT shows, so it carries the meaning. A unit test name is a statement, then an optional `when` condition. An integration test name is the player's flow. Each test checks the effect of an action: a ball lands on the court, soul is spent, an upgrade unlocks. Write no test for an action with no effect, such as dropping a bought ball back on the shop.

#### Every test

The rules here cover every test in every language. A test run outside GUT takes the unit test shape. A test in which the player drives a flow takes the integration test shape in any language.

- **Plain sentence.** The name reads as a plain sentence to someone who has not opened the code.
- **States in plain words.** A state is named in plain words: `test_ball_resting_at_edge_of_stack_is_not_on_stack` says `resting` where the code says `OUT_REST`.
- **No articles or possessives.** A name drops "the", "a", "an" and "its", which add no meaning.
- **Plain word roles.** Each word keeps its plain role, so a verb stays a verb: `test_dog_takes_all_balls_it_can_carry`, not `test_dog_takes_full_carry`.
- **Numbers only when they are the behaviour.** A number goes in a name only when that number is the behaviour. Otherwise the name says the behaviour in words.

#### Unit tests

- **Statement first.** The name opens on the claim the test checks: `test_apex_stays_under_cap_for_every_shot`.
- **Condition as `when`.** A scenario the test arranges follows the statement: `test_apex_stays_under_cap_when_bound_is_crossed_mid_frame`. A leading `with ...` clause leaves no statement.
- **Subject and verb.** The subject is the object under test, named as the game names it (the shop, the dog). Its verb names what that object does: `test_shop_excludes_owned_ball_when_no_extra_copies_allowed`, not `test_sellable_excludes_owned_ball`. Helping Hand lets the player control Sam; Sam returns the ball.
- **Exact setup words.** A condition names one state: `no_ball_in_play` names the court when Sam starts playing alone, where `empty_court` could mean no items.
- **Claim what the test arranges.** A test that serves one ball has no "next" ball in its name.
- **Input and result.** A test of a value or mechanism names the input and the literal result: `test_arc_bends_by_least_bend_when_under_cap`.
- **Literal words.** Name the value the test sets and the result it checks, not how the result feels: `test_apex_is_below_half_cap_when_low_drive_is_launched`, not `test_steep_entry_bends_harder`. Figures of speech and filler go: `excludes`, not `left_out`; `ball`, not `real_ball`.

#### Integration tests

- **Name the flow.** The name starts at the player's action: `test_buy_ball_and_drop_it_on_court`.
- **The player is implied.** The name states no player.
- **No expectation, no `when`.** The name says what the player does, not what the test expects: `test_let_go_before_paying_and_get_soul_back`.
- **Several checks along one flow.** A flow test asserts at each step of the flow.
- **One test per flow.** Before adding a test, read the names in its file. When the player's actions match one, add to that test's setup and checks.

### Comment a test only for a why the code cannot state

A test takes only `#` comments, written as [Comments](../CODE_STYLE.md#comments) sets out and placed directly above the line each one explains. A few words naming a table's row are also fine. The test name and the assertion messages carry the what, so a comment narrating a case adds nothing. A test file carries no header ("Tests for X"), no per-case narration and no `# --- group ---` divider. `.ci/check_comments.py` fails a comment block above the first `extends` or `class_name` of a test file, blank line or not, and one after it that a blank line cuts off from the line below, and a divider in any `.gd`.

### Format the body as arrange / act / assert

Split the test body into its testing-lifecycle chunks, one blank line between them: arrange (fixtures and preconditions), act (the single action under test), assert (the checks). A block of asserts starts on its own line, separated from the step above it. An act that returns a value has its own line and a named result. The expected value is named for what it is and never comes from the code under test.

```gdscript
func test_grab_live_ball_and_release_over_court() -> void:
	var key: String = BallManager.take("ball_alpha")
	var court_point := Vector2(50, -25)

	var live_ball: Ball = BallTracker.bring_into_play(key, Vector2.ZERO, Vector2(200, 0))

	await InputTestHelpers.drag_ball(self, live_ball, court_point)

	var reinstated: Ball = BallTracker.get_ball_for_key(key)

	assert_not_null(reinstated)
	assert_eq(reinstated.global_position, court_point)
```

The `blank-lines` commit hook (`.ci/gdscript/check_gd_spacing.py`) inserts the assert-block blank line for you.

### Pure logic gets tests with the change

A change that adds or alters pure logic ships with its unit tests. Each piece of logic usually gets up to three cases (normal, edge and exceptional), each proving a different behaviour. Layout maths gets the basic cases only, with none for pixel edges, near misses, clamps or the empty case.

Everything else is covered only when the user asks for tests, or when they're the explicit deliverable of the task.

## GUT feature reference

GUT 9.x is a third-party Asset Library plugin (`addons/gut/`); Godot 4 ships no built-in test framework. A test file `extends GutTest`; a test is any `func test_*` method. There are no custom display names, the function name is the title, so it carries the meaning (see "Name a test by what it tests" under Principles).

### Lifecycle

`before_all` / `before_each` / `after_each` / `after_all`. An inner `class X extends GutTest` is collected as its own group with its own lifecycle hooks; this is the only grouping GUT offers and it is one level deep (no nested-class nesting). Test order within a class is not guaranteed.

### Assertions

Prefer the signal asserts for behaviour that other systems hear; prefer public-state equality for the rest. The accessor/property assert helpers (`assert_accessors`, `assert_property`, `assert_exports`) pin a getter/setter pair by name, which is implementation, so avoid them unless the accessor contract itself is the player-facing surface.

### Parameterised tests

A table is for one calculation over several values, where the test's name is true of every row. Use `use_parameters` for it instead of N near-identical functions. One function runs once per row.

A table saves repeating the same test body for each set of numbers. It also puts the inputs side by side, so a missing or repeated row shows. The cost is that GUT reports a failing row by its index and values, where a plain test's name says what broke. So use a table only when its rows save real repetition, and write one or two rows as plain tests. In `tests/unit/paddle/ai/test_paddle_ai_reach.gd`, `test_paddle_targets_nearest_position_that_hits_ball` is a table because every row expects a position and the name holds for each.

A function that returns `true` or `false` gets one plain test per behaviour, each named for its behaviour and its answer. `PaddleAIReach.can_move_to` has `test_paddle_reaches_target_when_given_enough_time` and `test_paddle_cannot_reach_target_when_given_too_little_time`. Several numbers that prove one behaviour need only one test. In a table, one name would have to cover rows that expect `true` and rows that expect `false`, so it would be wrong for some of them.

Build the table with `ParameterFactory.named_parameters` so each row reads by column name (`row.time_to_contact`) instead of index (`row[0]`). Declare it at script level. A row may carry a short trailing comment naming the case it proves, such as `# one wind-up away: start at normal speed`. A row that needs more than that is a row to split into a test with a name:

```gdscript
var speed_scale_cases: Array = ParameterFactory.named_parameters(
	["time_to_contact", "contact_frame", "fps", "expected"],
	[
		[1.0, 3, 4.0, -1.0],  # further than a wind-up away: wait
		[0.75, 3, 4.0, 1.0],  # one wind-up away: start at normal speed
		[0.25, 3, 4.0, 3.0],  # exactly the cap
		[0.5, 0, 4.0, -1.0],  # no wind-up to play
	]
)


func test_anticipated_speed_scale(row = use_parameters(speed_scale_cases)) -> void:
	var speed_scale: float = PaddleSwingMath.anticipated_speed_scale(
		row.time_to_contact, row.contact_frame, row.fps, MAX_SPEED_SCALE
	)

	assert_eq(speed_scale, row.expected)
```

One calculation copied into a function per value collapses into a table like this one. This example is abridged; the full table lives in `tests/unit/paddle/test_paddle_swing_math.gd`.

### When a test file nears the method cap

`gdlintrc` sets `max-public-methods: 20` and `max-file-lines: 400`. A file that outgrows either usually has tables written out longhand, or a class doing two jobs. Work through the fixes in this order:

1. Cases that are one calculation over several values become one parameterised test. If the plain tests still take the file past 20, one function's tests move to a concern file, `test_<class>.<concern>.gd`.
2. Functions only ever called together fold into one function, and their tests fold with them.
3. Only if the class holds two concerns, split the class. Its tests follow each new class into files named for it (`test_<class>.gd`).

`PaddleSwingMath` went from 20 test functions to 5 this way: three timing helpers only used in sequence (`speed_scale_for_contact_time`, `wind_up_fits` and `can_wait_for_wind_up`) folded into `anticipated_speed_scale`, while `time_to_contact` and `resolve_contact_frame` stayed, and the cases became a table.

### Naming a test file

A test file for a whole class is `test_<class>.gd`. A test file that covers one concern of a class is `test_<class>.<concern>.gd`, with the class in snake_case before the dot. The part before the dot is the stem of a script under `scripts/`, and `.ci/gdscript/check_test_names.py` checks it for `tests/unit` and `tests/node`, bar `tests/unit/build`. A concern file needs no whole-class sibling, for example `tests/unit/shop/test_shop_shelf.sellable.gd`.

The dot keeps the class under test readable from the file name, and a class's files sort together. GUT loads any file whose name begins with `test_` and ends with `.gd` (`_get_files` in `addons/gut/gut.gd`).

### Driving and waiting (integration)

Wait on what the player would see: `wait_until`, `wait_for_signal`, `wait_physics_frames`, `await get_tree().physics_frame`. The suite runs one fixed frame per physics tick (see How the suite runs), so these waits count game time and cost almost no wall-clock time. Leave `simulate(obj, times, delta)` to unit tests: it calls `_process`/`_physics_process` directly and never steps the physics server, so nothing collides.

### Physics nodes need the scene tree

`RigidBody2D.linear_velocity` doesn't work until the node is in the tree. Always `add_child_autofree()` before setting velocity. Set `gravity_scale = 0.0` to prevent drift during `await` pauses.

### Clear autoloads before instantiating a node under test

Nodes read autoloads directly, meaning they are carried between tests. Clear the autoload's state in a `before_each` to make sure state is not leaked. `_ready` fires on `add_child()`, so anything the node reads or connects binds whatever was live at that moment; state assigned afterwards still lands, but too late for the signals `_ready` already wired.

### How the suite runs

Run it with `./.ci/run_gut.sh`, which CI matches. It passes `--fixed-fps` set to the project's physics tick rate, so each frame advances exactly one physics tick and runs as fast as the machine allows: physics behaves as in play, timers and tweens keep game time, and real-time play costs no wall-clock time. `.gutconfig.json` drives the rest: all of `res://tests/`, subdirs included, exit on failure. Filter a run with `-gdir` plus `-gprefix`, e.g. `-gdir=res://tests/unit/ball -gprefix=test_ball_apex`.

### A green GUT run is the authority for "does it compile", not `--check-only`

`godot --headless --check-only --script <file>` reports "Compilation failed" on any script that references an autoload singleton (`ItemManager`, `GameRules`, `Stats`) or a global `class_name`, because the isolated check loads no autoloads. The script is fine; this is an open engine bug ([godotengine/godot#111515](https://github.com/godotengine/godot/issues/111515), `--debug` even crashes on it). Validate in project context instead: a GUT run loads every script with autoloads up. When an isolated check disagrees with a green suite, trust the suite.

## Known gaps

The physics dispatch path is not covered by automated tests. It requires real physics collisions and is intentionally left as a manual QA item.

Visual rendering, sprites, and animations are not unit tested. CI does not pull LFS assets for the test job.

## Test budget

The full GUT suite is fast, and we like it that way. The rule of thumb: a new case should not push the per-case average up. Run the suite, note the wall time, add your case, run it again; if the average per test got slower, the fixture is doing too much real-time work.

Waiting on frames is cheap under fixed frames, so a slow test is usually doing too much game: building more scene than its flow needs, or playing a long stretch where the arrange step could start the ball closer to the moment under test.

## CI

Tests run on every push to non-main branches via `.github/workflows/test.yml`. The `logs/` directory must be created before running GUT (`mkdir -p logs`) to prevent a crash from GUT's file logger.

CI is strict about output noise. The build fails on any `WARNING`, `ERROR`, `SCRIPT ERROR`, `USER WARNING`, or `USER ERROR` line in the GUT output, and on any orphan count (per-test `N Orphans` where `N > 0`) or exit-time `ObjectDB instances leaked at exit`. We are strict because leaks compound: a few orphans per test become impossible to triage later, and warnings hide real regressions in the noise.

If your change introduces a leak, fix it before pushing rather than carrying it forward. The two surfaces, per-test orphans and exit-time leaks, are independent, so it is worth checking both; grepping one will not catch the other.

There is one warning class we deliberately filter: Godot's cold-cache UID lookup, which fires on a first-run `--import` even when the project is valid. The filter lives in the workflow's `Leak gate` step and matches the warning pattern plus the paired `Failed loading resource` ERROR that follows it. The upstream Godot issues that track this are [#101677](https://github.com/godotengine/godot/issues/101677), [#115205](https://github.com/godotengine/godot/issues/115205), [#109636](https://github.com/godotengine/godot/issues/109636), and [#100228](https://github.com/godotengine/godot/issues/100228). The workaround in the project is to declare autoloads with `res://` paths rather than `uid://` paths so the import order does not depend on the cache; if you are adding a new autoload, follow that pattern and you will not trip the filter.
