# Code Style

This is the short list of conventions for how Volley! code reads. It has sections for all code, Python and GDScript. `gdformat` and `gdlint` handle most of the mechanical rules for GDScript; this file is for the project-specific calls those tools cannot make. How the code is put together lives in [`BEST_PRACTICES.md`](BEST_PRACTICES.md).

These patterns exist because they have repeatedly made the code easier to read, easier to refactor, and easier to onboard new contributors onto. If one feels wrong for your situation, open the PR and we will work it out.

## All code

These apply in every language the repo holds: GDScript, Python, shell, and workflow YAML.

### Full words

In file names, variable names, function names, and comments, write the word out. `paddle_velocity` reads better than `pdl_vel`; `current_state` reads better than `cur_st`. The few extra letters are easier to write than the guesswork is to read.

A handful of project-wide abbreviations have stuck (`id`, `url`, `ui`, `ms`) and are fine. If you are about to invent a new one, spell it out instead.

No single-letter names, loop indexes and lambda parameters included. A loop index gets a real name, `<thing>_index`. `_` is allowed for a value you discard.

### Descriptive variable names

Name variables for what they represent in the system. `spawned_ball`, `elapsed_seconds`, `remaining_descent` will tell a reader what they are looking at.

### Comments

**A `#` comment explains why.** If one is needed at all, it is one line, or two when a second sentence earns it, and it explains *why* the code looks the way it does. The reader can already see *what* it does from the code itself. Multi-line block comments and narrative explanations are wonderful in design docs. In code they tend to rot.

```gdscript
# Read placement state directly so a mid-drag overlay does not skew capacity.
var equipped_count := _count_equipped_from_state()
```

rather than:

```gdscript
# This function counts equipped items by iterating the item_placements
# dictionary and checking each placement against the EQUIPPED enum value.
# It returns the count as an integer.
var equipped_count := _count_equipped_from_state()
```

A quick test: if removing the comment would not confuse a future reader, you do not need it.

**A `##` doc comment goes where the Godot editor shows it to someone who is not reading the file.** In GDScript, that is the class header, which appears in the Create Node dialog and the class reference, and every `@export`, which appears as the inspector tooltip. Every public function, static ones included, carries one as well: its name has no leading underscore, and its docstring says what the name leaves out, such as a unit, where a value comes from, when it is valid, a side effect or what null means. A docstring never restates the name, narrates the body, lists fields or names the callers. A private function needs none. Every other public member (signal, public variable, constant) gets one when its name and signature leave out what it is. A docstring says what a thing is for the caller, not how it works inside. A variable's docstring is one line. Docstrings stay on the public surface.

The class doc is the first `##` block in the file, before any member, in a line or two saying what the class is for. Godot's parser takes the first `##` block before the first member, so above `class_name` works, as `ball_state_config.gd` shows.

```gdscript
## Per-PlayState physics and collision config.
## Ordering-sensitive steps stay imperative around apply().
class_name BallStateConfig
extends Resource
```

```gdscript
## Emitted on reaching its destination.
signal landed(soul_value: int)

## How long the mote drifts on its opening heading before it starts homing.
@export var attract_delay := 2.0
```

A `##` docstring is BBCode, since the editor help renders BBCode and shows Markdown backticks literally. The tags worth reaching for are `@deprecated`, `@experimental`, `@tutorial`, `[param name]` for a parameter of the function, the `[member x]`, `[method x]`, `[signal x]`, `[constant x]`, `[enum x]` and `[ClassName]` cross-references that link one symbol to another, and `[code]...[/code]` for a literal value. A docstring uses no backticks and no styling tags such as `[b]`, `[br]` or `[codeblock]`, with one exception: `[color=#7fd4ff]glow[/color]` shows the colour a documented value is or produces, using the real colour from the code or scene, only on a constant or fixed colour and never on a tunable `@export`, whose value can change in the inspector, and never as emphasis. A plain `#` comment keeps its backticks. New code gets `##` as the rule above sets out, and edited code gains it on the members you touch.

Both comment kinds join their clauses with full stops and commas, so two thoughts become two short sentences:

```gdscript
## Dead-zone floor (degrees off horizontal). Bounces never land closer than this to pure horizontal.
```

A comment line past 100 characters holds one sentence. When two sentences would run past 100 characters on one line, give each its own line:

```gdscript
# A caller that stored the ball before it entered the tree keeps that state.
# Only a ball that is still at its default serves itself on ready.
```

`.ci/check_comments.py` flags both on commit: a semicolon in comment prose, and a long line holding several sentences. A semicolon inside a code span is fine.

When a comment runs to two lines, each line holds whole sentences. A sentence is never split across the line break. A comment block is two lines at most, and two is not usual. A GDScript file header is one or two lines. `.ci/check_comments.py` enforces the length. One blank line separates the header from the class line, and `.ci/gdscript/check_gd_spacing.py` enforces that.

### Blank lines

When in doubt, add the blank line. A function body reads as a few short steps, not one dense block. In every language, a blank line goes above `if`, `for`, `while`, and `return`.

GDScript carries the fuller rule. Leave a blank line:

- above `if`, `for`, `while`, `match`, `return`, and `await`;
- after an indented block ends, before the next statement at the outer level;
- around a signal emit, so emits form their own group apart from other calls;
- above a full-line `#` comment, which starts its own step with the line below it (no blank line when the comment is first in its block or sits above `elif` / `else`):

```gdscript
	total += 1

	# the shop closes at zero
	if total == 0:
```

Two exceptions: the first line inside a block needs no blank line above it, and `elif` / `else` follow their block directly. Consecutive `var` declarations stay together as one group.

```gdscript
func buy(upgrade_key: StringName) -> bool:
    if not can_buy(upgrade_key):
        return false

    var cost := get_next_cost(upgrade_key)
    var new_level := get_level(upgrade_key) + 1

    SaveManager.upgrades.levels[upgrade_key] = new_level
    EconomyManager.subtract_soul(cost)

    upgrade_level_changed.emit(upgrade_key, new_level)

    SaveManager.save()

    return true
```

**Build, then use.** A run of `var` lines, together with the lines straight after them that act on those variables (assign them, set their fields, call their methods), is one step. When that step is two or more lines and two or more lines follow it in the same block, a blank line separates them.

```gdscript
var slot: KitSlot = KitSlotScene.instantiate()
slot.slot_index = index

slot_container.add_child(slot)

_slots.append(slot)
```

**A declaration opens a step.** A `var` line that follows another statement in the same block gets a blank line above it, and consecutive `var` lines stay together. A comment above the `var` travels with it, so the blank line goes above the comment.

```gdscript
total += 1

var cost := get_cost()
```

**Entering the tree is its own step.** A call to `add_child`, `add_sibling` or `reparent` gets a blank line above and below it, and consecutive calls stay together as one group.

```gdscript
var mote := Mote.new()

add_child(mote)

mote.start()
```

**An assert block is its own step.** A run of `assert` and `assert_*` calls gets a blank line above and below it, and consecutive asserts stay together. A multi-line assert counts as one block. No blank line is needed when nothing follows the block, or it sits above `elif` / `else`.

```gdscript
var ball := spawn_ball()

assert_eq(ball.speed, 0.0)
assert_true(ball.is_resting())

ball.launch()
```

A documented member starts its own block: leave a blank line above its `##` doc comment, so each export or variable reads with its note. An undocumented run of exports stays together, and the first member under an `@export_group` needs no blank line.

```gdscript
@export var glow: Sprite2D
@export var colour := Color.WHITE

## Full rise-and-fall loops per second.
@export var loops_per_second := 1.0

## How much the glow swells at the top of its pulse.
@export var glow_pulse := 0.15
```

**A statement that runs past one line starts its own block.** This covers a statement in a function body, such as a call, an assignment or a `return`, and a top-level `const`, `var` or `enum`, where brackets carry it over several lines. Leave a blank line above it (above its annotations or comment, when it has them) and one below its last line. Leave out the line above at the start of a block, and the line below before a dedent or a closing line. Consecutive asserts, emits or tree entry calls stay one group, and a wrapped `if`, `for`, `while` or `match` header follows the rules for its keyword. Statements in a lambda inside brackets are not covered.

```gdscript
_clear_save_button = _add_button(
	"Clear Save", "Click twice to wipe the save and start again", _on_clear_save_pressed
)

_stop_asking()
```

`.ci/gdscript/check_gd_spacing.py` checks these on commit; run it with `--fix` to insert the missing lines.

### Folder layout

A folder holds at most 10 direct files of any type, not counting `.uid` or `.import` sidecars. The repository root, `addons/`, `.github/workflows/` and `docs/spikes/` are exempt. GitHub only reads workflows from one flat folder, and the spikes are a dated archive with an index. `.ci/check_folder_layout.py` checks that limit on every folder a change touches.

Files that share a subject can move into a subfolder without waiting for that limit. A subfolder takes at least 3 files and a cohesive noun for a name, such as `scripts/dev/overlays` or `scripts/dev/panels`, never `misc` or `utils`. Move a file with `git mv` and carry its sidecar with it so its uid stays stable. Nothing shipped moves under a `dev/` prefix, because release exports exclude `scripts/dev/*` and `scenes/dev/*`.

### Scripts and workflows

A workflow's `run:` step calls a named script. It does not hold logic inline. A step of a few lines is fine. Scripts live in `.github/scripts/` when CI alone uses them, and in `.ci/` when lefthook calls them too.

Reach for the tool that does the plumbing. `gh api --paginate` pages for you, and `gh` handles the auth, so a hand-rolled `curl` loop with its own paging and headers is not needed.

Where shell gets dense, write the script in Python with small named functions, laid out as under Python below. Dense means a long `jq` filter, or a pipeline of more than three stages.

The test for every script is whether someone new to it can read it once and say what it does.

## Python

A tracked Python file holds at most 400 lines, the `max-file-lines` in `gdlintrc` that caps GDScript. `.ci/gdscript/check_python_file_length.py` checks it, and lists the few files already over, each with its current length as a ceiling. Growing or shrinking a listed file without updating its number fails.

### Script order: helpers, `main()`, guard

A Python script defines its helpers first, then `main()`, then ends with `if __name__ == "__main__":` calling `main()`. `main()` returns the exit code, which the guard passes to `sys.exit`. A reader meets the pieces before the function that composes them. Importing the module does not run `main()`.

```python
import sys


def tracked_files():
    ...


def main():
    files = tracked_files()
    ...

    return 0


if __name__ == "__main__":
    sys.exit(main())
```

## GDScript

### `@abstract` on the declaration's line

`@abstract` sits on the same line as the `class_name`, `class` or `func` it marks: `@abstract class_name DropTarget`, `@abstract func can_accept(...)`. Godot's [style guide](https://docs.godotengine.org/en/4.7/tutorials/scripting/gdscript/gdscript_styleguide.html#class-declaration) puts a script's `@abstract` on its own line above `class_name`, but `gdformat` always joins them and has no option to keep them apart; its maintainer chose one form for every `@abstract` ([gdtoolkit#400](https://github.com/Scony/godot-gdscript-toolkit/issues/400)). Write the form the formatter keeps.

### Method order: system, public, private

Order a script's methods in three groups: Godot engine callbacks (`_ready`, `_physics_process`, `_init`, and the like), then public methods (no leading underscore), then private helpers (leading underscore). Within each group, order by call sequence where one exists, callers before callees.

A reader opening the file meets the engine's entry points first, then the interface other scripts call, then the implementation only this script needs. That order matches how a reader actually approaches an unfamiliar class: what does Godot call, what can I call, how does it work.

```gdscript
func _ready() -> void:
    ...


func _physics_process(_delta: float) -> void:
    ...


func bind_tracker(tracker: BallReconciler) -> void:
    ...


func is_enabled() -> bool:
    ...


func _select_tracked_ball() -> Ball:
    ...
```
