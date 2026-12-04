# Code Style

Welcome. This is the short list of conventions we follow in Volley!: the rules for all code first, then the ones specific to GDScript. `gdformat` and `gdlint` handle most of the mechanical stuff for GDScript; this file is for the project-specific calls those tools cannot make.

These patterns exist because they have repeatedly made the code easier to read, easier to refactor, and easier to onboard new contributors onto. If one feels wrong for your situation, open the PR and we will work it out.

## All code

These apply in every language the repo holds: GDScript, Python, shell, and workflow YAML.

### Full words

In file names, variable names, function names, and comments, write the word out. `paddle_velocity` reads better than `pdl_vel`; `current_state` reads better than `cur_st`. The few extra letters are easier to write than the guesswork is to read.

A handful of project-wide abbreviations have stuck (`id`, `url`, `ui`, `ms`) and are fine. If you are about to invent a new one, spell it out instead.

### Descriptive variable names

Name variables for what they represent in the system. `spawned_ball`, `elapsed_seconds`, `remaining_descent` will tell a reader what they are looking at; `b`, `t`, `n` will not.

Loop counters in a five-line block where the iteration variable is obvious (`for i in range(...)`) are fine as is. Longer or nested loops earn a real name.

### Comments: one line, WHY only

If a comment is needed at all, it is one line and it explains *why* the code looks the way it does. The reader can already see *what* it does from the code itself. Multi-line block comments and narrative explanations are wonderful in design docs; in code they tend to rot.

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

Comments join their clauses with full stops and commas, so two thoughts become two short sentences:

```gdscript
## Dead-zone floor (degrees off horizontal). Bounces never land closer than this to pure horizontal.
```

`.ci/check_comments.py` flags a semicolon in comment prose on commit. One inside a code span is fine.

When a comment runs to two lines, each line holds whole sentences. A sentence is never split across the line break. A comment block is two lines at most, and two is not usual. A file header, module docstring included, is two lines, or three only for a reason the code cannot show, such as a security constraint.

### Tunables are named

A number or string that might want tuning is named rather than buried in an expression: a named constant in a script, a workflow variable (`env:`) in a workflow. In GDScript the named value lives in data, as the GDScript section describes.

### Blank lines above control flow

In Python, as in GDScript, a blank line above `if`, `for`, `while`, and `return` keeps a function body reading as short steps. Nothing enforces it there.

## GDScript

### Blank lines inside functions

When in doubt, add the blank line. A function body reads as a few short steps, not one dense block.

Leave a blank line:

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

A documented member starts its own block: leave a blank line above its `##` doc comment, so each export or variable reads with its note. An undocumented run of exports stays together, and the first member under an `@export_group` needs no blank line.

```gdscript
@export var glow: Sprite2D
@export var color := Color.WHITE

## Full rise-and-fall loops per second.
@export var loops_per_second := 1.0

## How much the glow swells at the top of its pulse.
@export var glow_pulse := 0.15
```

`.ci/check_gd_spacing.py` checks these on commit; run it with `--fix` to insert the missing lines.

### `@export` for child nodes, not `@onready`

Wire child node references through `@export var name: NodeType` (or `@export var name: NodePath`) rather than `@onready var name = $Path`. Exports survive scene renames, fail loudly when the wire breaks, and show the dependency in the inspector, all of which save time the next time someone reorganises a scene.

```gdscript
@export var hit_sound: AudioStreamPlayer
@export var collision: CollisionShape2D
```

`@onready` exists in GDScript for deferring evaluation of an arbitrary expression until the node enters the tree, beyond simply caching child references. Something like `@onready var damage = base_damage * difficulty_multiplier` waits for dependencies to populate. That use case is what `@onready` was designed for, and `@export` cannot replace it.

The project has no `@onready` in production code today, including the deferred-computation case, so you should not need to add one. If you find a case where `@export` genuinely cannot cover the dependency, flag it in the PR thread and we will sort it out together.

### File docs

A file doc (the `##` under `class_name` and `extends`) is at most two lines and exists only to explain a reason, constraint, or choice the class name and code do not show. If it restates what the code does or a value it already holds, it should not exist; most classes need none.

### Tunables live in data

Numbers, thresholds, durations, speeds. If a value might want tuning without a code edit, promote it to an `@export var`. When three or more related tunables move together (a movement profile: acceleration, top speed, decel, for instance), cluster them into a `Resource` subclass with its own `.tres` file so they can be edited from the inspector, shared across instances, and saved separately.

Use `:=` on an `@export` the same as any other var when the default value's type is unambiguous; Godot infers the export type from the literal.

```gdscript
@export var walk_speed := 200.0
```

For clusters:

```gdscript
class_name TimeoutConfig
extends Resource

@export var descent_speed := 1200.0
@export var walk_duration_seconds := 0.6
@export var equip_pose_offset_x := -192.0
```

The script holds the defaults; the `.tres` holds whatever values are in play. Designers and contributors can tune values without touching the source.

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

### `Resource` subclass when a cluster forms

You will notice when you are reaching for the third related `@export` on a node that the values clearly belong together: a movement profile, a visual style block, an item definition. That is the moment to promote them to a `Resource` subclass and store the values in a `.tres`. Loose exports work for one or two values; once a cluster forms, they tend to scatter what should travel together.

A useful diagnostic: count the degrees of freedom. If most of the resource's fields are exercised by the live use cases, it earns its `Resource`. If only one or two ever vary, the cluster is premature, and keeping them as loose exports is the kinder call.
