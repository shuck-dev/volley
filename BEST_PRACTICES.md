# Best Practices

These are the design calls that keep Volley! code easy to change. [`CODE_STYLE.md`](CODE_STYLE.md) covers how the code reads; this file covers how it is put together. Reviewers check these.

If a practice here feels wrong for your situation, open the PR and we will work it out.

## Tunables

Name a number or string that might want tuning, so it isn't buried in an expression: a constant in a script, an `env:` variable in a workflow. In GDScript a value you might tune without a code edit is an `@export var`, with `:=` when the type is unambiguous.

```gdscript
@export var shake_distance := 6.0
```

Gather related exports once there is a third. Use `@export_group` when the values belong to this node alone. Use a `Resource` subclass with its own `.tres` when they are shared across instances, swapped as a set or saved separately, as `PaddleConfig` is:

```gdscript
class_name PaddleConfig
extends Resource

@export var paddle_speed := 560.0
```

The script holds the defaults and the `.tres` holds the values in play. If only one or two of a resource's fields ever vary, it is premature: use a group or loose exports.

### An `@export` for a tuned value, a `const` for a fixed one

A value tuned by eye or by play is an `@export`, never a `const`. A `const` holds only what nothing should tune: a value other code relies on, such as a sweep angle two scripts share, or a fixed fact, such as a slot count the save format depends on.

Name each `@export_group` after the part it shapes, not a catch-all such as Look or Appearance. A group holds at most five exports, and the ungrouped ones at the top of a script count as a group. `.ci/gdscript/check_export_groups.py` checks both.

```gdscript
@export_group("Hand")
@export var hand_length := 40.0

@export_group("Spark")
@export var jolt_angle := 0.2
```

### A `Resource` answers questions about its own fields

A `Resource` may hold pure methods: they read its own fields, take any outside state as arguments and return an answer. Nodes, managers and `RefCounted` systems own the rest: strategy objects, actions on the game, autoload and scene-tree reads, signals and runtime state. `UpgradeDefinition.can_buy_at` is pure because the caller passes in the levels and the balance:

```gdscript
func can_buy_at(owned_level: int, required_level: int, soul_balance: int) -> bool:
	...
```

Treat a loaded `Resource` as read-only. `load()` and `preload()` hand every holder the same cached instance, so a write reaches all of them ([Godot docs](https://docs.godotengine.org/en/stable/tutorials/best_practices/godot_interfaces.html)). Call `duplicate()` first when a copy needs separate state.

## GDScript

### `@export` for child nodes, not `@onready`

Wire child nodes through an `@export` of the node type or a `NodePath`, not `@onready var name = $Path`. An export survives scene renames, fails loudly when the wire breaks and shows in the inspector.

```gdscript
@export var collision: CollisionShape2D
```

`@onready` is for deferring an expression until the node enters the tree, such as `base_damage * difficulty_multiplier`. Production code has none today, deferred expressions included, so you should not need one. If an `@export` cannot cover your case, flag it in the PR thread.

### Every export is a scene wire

The scene must wire every exported node or resource reference: `tests/smoke/test_scene_wiring.gd` instantiates each root scene and fails on a null one. A reference that code assigns at runtime, such as the paddle the court gives its autoplay controller, is a plain `var`.

A reference a scene may leave empty goes in `@export_group("Optional")`, placed last so it needs no closing reset.

```gdscript
@export var racket_hitbox: RacketHitbox

@export_group("Optional")
@export var swing_zone: Area2D
```

### One owner per piece of scene geometry

Each piece of scene geometry has one owner node, and logic works on plain values read from it. A second hand-placed marker would stay behind when the owner moves. A marker carries only what no node owns, such as the x of a spawn column.

The court floor's collider owns the floor height. `Court.floor_top()` reads its top edge, and other heights are that value plus a named offset.

### No singleton groups

A node group holds a set of nodes that code acts on together. `drop_targets` is one: the drag controller asks each member whether it accepts a release.

```gdscript
for target: Node in get_tree().get_nodes_in_group(&"drop_targets"):
	...
```

A group with one member, used to find that node from anywhere, is a singleton group. Reach a single node directly instead:

- **In the same scene,** wire an `@export`, which the [scene wiring test](#every-export-is-a-scene-wire) checks.
- **Across scenes, or for a node created at runtime,** the parent that instances the node passes the reference down, through a call such as `setup(court)` that asserts its argument.
- **To tell a distant node something happened,** emit a signal and let the parent that holds both ends connect them. Signals travel up the tree, calls travel down.
- **For a tool that outlives scenes,** such as the dev HUD, watch `node_added` for the type it needs and drop the reference on that node's `tree_exiting`.

A direct reference is visible and searchable, and it fails where the fault is. A group lookup that finds nothing hands back an empty array or a null with no error. `.ci/gdscript/check_singleton_groups.py` rejects `get_first_node_in_group`.

### Hand placed items their references through a link node

When one spawner places many kinds of item and only some need references from it, give those item scenes a link node: a small child that declares the references and takes them through an asserted `setup`. The item wires the link as an `@export`. `VenueItemPlacer` fills the `PlacementLink` of the items that carry one, such as the feeder:

```gdscript
var link: PlacementLink = PlacementLink.find_in(item)

if link != null:
	link.setup(drag_controller, court.global_position, self)
```

`find_in` searches the item's direct children by type. It is the one lookup [Cast once with `as` and a null guard](#cast-once-with-as-and-a-null-guard) allows, because whether an item has a link varies, so the spawner has no typed reference to hold.

A shared base class cannot carry this contract, because each item already extends its own base, and GDScript has no interfaces: `trait` is reserved but not implemented in 4.7 ([Godot proposal](https://github.com/godotengine/godot-proposals/issues/6416)). With a link, a new item needs no spawner change, and its references stay typed, with no `has_method`.

### Cast once with `as` and a null guard

Cast when a value's type is genuinely dynamic, such as an `InputEvent` in `_input`, a body in a collision callback or a base-typed property like a collision shape's `shape`. `as` returns `null` for the wrong object type, so one cast replaces `is` plus a second cast:

```gdscript
# Before
if body is Ball:
	var ball := body as Ball

# Preferred
var ball := body as Ball

if ball == null:
	return
```

A built-in type is different: a failed `as` raises an error. When a `Variant` may hold the wrong built-in type, use a constructor or a typed declaration ([Godot docs](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html)).

A lookup is not dynamic: `get_node`, a search of a group or of children, an untyped `get("member")` or a walk up `get_parent()`. You know the type as you write it, and a cast hides a missing reference behind the guard. Use a typed reference instead: an [`@export`](#export-for-child-nodes-not-onready), a reference held by the [code that creates the node](#no-singleton-groups) or a typed member on the owning class.

```gdscript
# Before
var racket_collider: RacketColliderOverlay = overlay.get_node("RacketColliderOverlay")
racket_collider.racket_hitbox = paddle.racket_hitbox

# Preferred: DevOverlay exports racket_collider and its scene wires it
overlay.racket_collider.racket_hitbox = paddle.racket_hitbox
```

When the set itself is the contract, such as every `UpgradeNode` under the upgrade board, filter the children by type, because an exported list can drift:

```gdscript
upgrade_nodes.assign(
	get_children().filter(func(child: Node) -> bool: return child is UpgradeNode)
)
```

### `@abstract` for methods every subclass must provide

A subclass that skips an `@abstract` method fails when the script parses. An `assert(false)` stub complains only when called in a debug build, and needs a dummy return.

```gdscript
@abstract class_name DropTarget
extends Area2D

@abstract func accept(_item: HeldBall, _world_position: Vector2, _gesture_velocity: Vector2) -> bool
```

An abstract class cannot be attached to a node, so check that no scene uses the base script first.

### Typed maths: `absf`, `signf`, `minf`, `maxf`, `clampf`, `maxi`

The plain `abs`, `min`, `max` and `clamp` take and return a `Variant`, which loses the type and the analyser's checks. Use the typed forms, with `i` for integers (`maxi`, `mini`, `clampi`).

```gdscript
global_position.x = clampf(global_position.x, clamp_min, clamp_max)
```

### A small class or named enum for a record or a state

Hold a record in a small inner class, not a string-keyed dictionary, where a mistyped key shows up only at runtime, if at all, and reads need casts. With a class the typo is a parse error.

```gdscript
class CursorSample:
	var time := 0.0
	var position := Vector2.ZERO
```

A state is a named enum, not a bare `int`. Keep explicit values on an enum saved to disk, since those numbers are the save format.

```gdscript
func _derive_cursor_state(world_position: Vector2) -> CursorState.State:
	...
```

### Let the engine drop connections when a node is freed

Godot removes a freed object's signal connections, so a node that connects to an autoload needs no `_exit_tree` to disconnect. A manual disconnect there also breaks on reparenting, which fires `_exit_tree` again without a second `_ready`.

```gdscript
func _ready() -> void:
	BallTracker.ball_removed.connect(_on_tracker_ball_removed)
```

Do disconnect from a node you track but don't own, such as a ball watched through `tree_exiting`, when you stop watching it.

### Read state on ready, not from a deferred signal

A node that shows state reads it in `_ready` and connects to the signal for later changes. Autoloads are ready before scene nodes, and children before parents, so a start-up signal can fire before its listener connects. Deferring the signal only hides that order.

```gdscript
ProgressionManager.partner_recruit_available.connect(_on_partner_recruit_available)

for partner in ProgressionManager.get_open_recruit_offers():
	_on_partner_recruit_available(partner)
```

Keep `call_deferred` for a change the engine refuses at that moment, such as adding a physics body inside a collision callback. `queue_free` needs no defer, because it already waits for the frame to end.

### `&"..."` literals for actions and groups on per-frame paths

A `StringName` is built once and compared by pointer, but a plain `String` is converted on every call. Prefix action and group names with `&` in `_process`, `_physics_process` and anything they call.

```gdscript
var direction := Input.get_axis(&"paddle_up", &"paddle_down")
```
