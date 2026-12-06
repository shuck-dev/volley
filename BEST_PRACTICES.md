# Best Practices

These are the design calls that keep Volley! code easy to change. [`CODE_STYLE.md`](CODE_STYLE.md) covers how the code reads; this file covers how it is put together. Reviewers check these, since no tool can.

If a practice here feels wrong for your situation, open the PR and we will work it out.

## Tunables

A number or string that might want tuning is named rather than buried in an expression: a named constant in a script, a workflow variable (`env:`) in a workflow.

In GDScript the named value lives in data. Numbers, thresholds, durations, speeds: if a value might want tuning without a code edit, promote it to an `@export var`. Use `:=` on an `@export` the same as any other var when the default value's type is unambiguous; Godot infers the export type from the literal.

```gdscript
@export var walk_speed := 200.0
```

When you reach for the third related `@export` on a node, the values clearly belong together: a movement profile, a visual style block, an item definition. Loose exports work for one or two values; once a cluster forms, they tend to scatter what should travel together. Gather them one of two ways:

- **`@export_group`** when the values belong to this node alone. They sit together in the inspector and stay in the scene.
- **A `Resource` subclass** with its own `.tres` file when the values are shared across instances, swapped as a set, or saved separately.

```gdscript
@export_group("Refusal")
## How far the node swings each way when a click is refused.
@export var shake_distance := 6.0

## Length of the whole shake, in seconds.
@export var shake_duration := 0.24
```

For a shared set:

```gdscript
class_name MovementConfig
extends Resource

@export var fall_speed := 1200.0
@export var walk_duration_seconds := 0.6
@export var pose_offset_x := -192.0
```

The script holds the defaults; the `.tres` holds whatever values are in play. Designers and contributors can tune values without touching the source.

A useful diagnostic: count the degrees of freedom. If most of the resource's fields are exercised by the live use cases, it earns its `Resource`. If only one or two ever vary, the `Resource` is premature: use a group or loose exports.

### A `Resource` answers questions about its own fields

A `Resource` may hold pure methods: they read its own fields, take any outside state as arguments, and return an answer. A `ShopItem.can_buy_at` takes the owned level, the required level and the gold balance, so the item never reaches for them.

```gdscript
## Whether the next level can be bought from owned_level with the given gold balance.
func can_buy_at(owned_level: int, required_level: int, gold_balance: int) -> bool:
	if not is_unlocked_by(required_level) or is_maxed_at(owned_level):
		return false

	return gold_balance >= get_next_cost_at(owned_level)
```

Anything beyond pure methods needs a greater architecture. Nodes, managers or `RefCounted` systems own strategy objects, actions on the game, autoload and scene-tree reads, game signals and runtime state.

Treat a loaded `Resource` as read-only. `load()` and `preload()` hand every holder the same cached instance, so a write reaches all of them ([Godot docs: Godot interfaces](https://docs.godotengine.org/en/stable/tutorials/best_practices/godot_interfaces.html)). Call `duplicate()` first when a copy needs its own state.

## GDScript

### `@export` for child nodes, not `@onready`

Wire child node references through `@export var name: NodeType` (or `@export var name: NodePath`) rather than `@onready var name = $Path`. Exports survive scene renames, fail loudly when the wire breaks, and show the dependency in the inspector, all of which save time the next time someone reorganises a scene.

```gdscript
@export var hit_sound: AudioStreamPlayer
@export var collision: CollisionShape2D
```

`@onready` exists in GDScript for deferring evaluation of an arbitrary expression until the node enters the tree, beyond simply caching child references. Something like `@onready var damage = base_damage * difficulty_multiplier` waits for dependencies to populate. That use case is what `@onready` was designed for, and `@export` cannot replace it.

Production code should rarely need an `@onready`, including for the deferred-computation case. If you find a case where `@export` genuinely cannot cover the dependency, flag it in the PR thread and we will sort it out together.

### Every export is a scene wire

An `@export` node or resource reference is a promise that the scene wires it. A null one means the wire is missing, and the scene-wiring test fails on it: the test instantiates every root scene and reports each exported node or resource that is still null outside an optional group.

When code assigns a reference at runtime instead of the scene, declare a plain `var`. A level gives its autoplay controller the player it spawns, and a debug HUD hands each overlay the sprite or hitbox it draws. Those are injections, not scene wires, so an `@export` on them would make a null export ambiguous.

A reference the scene may legitimately leave empty goes in `@export_group("Optional")`. Put that group last in the export list so it needs no closing reset.

```gdscript
@export var hitbox: Hitbox
@export var ground_ray: RayCast2D

## Absent on minions, which have no reach zone.
@export_group("Optional")
@export var reach_zone: Area2D
```

### No singleton groups

A node group holds a set: nodes that code acts on together. `damageable` is one. Every damageable node joins it, and an explosion asks each member whether it is in reach, then hits the closest.

A singleton group is a group with exactly one member, used to find that node from anywhere in the tree. Reach a single node through a direct reference instead:

- **In the same scene,** wire an `@export` and check it with `assert(node != null)` in `_ready`, so a broken wire stops a debug run at the source.
- **Across scenes, or for a node created at runtime,** the parent that instances the node passes the reference down, through a call such as `setup(level)` that asserts its argument.
- **To tell a distant node that something happened,** emit a signal, and the parent that holds both ends connects them. Signals travel up the tree, calls travel down.
- **For a tool that outlives scenes,** such as a debug HUD, watch `node_added` for the type it needs, and drop the reference on that node's `tree_exiting`.

Why a direct reference wins:

- **The dependency is visible.** An `@export` shows in the inspector and in the scene file, and a `setup` call shows at the call site, so the dependency is explicit and easy to search for. A group is visible to the whole tree, so any script can reach into it, and the lookup hides the dependency inside a function body until it breaks.
- **It fails at the source.** An asserted reference stops a debug run the moment it is missing. A group lookup that finds nothing hands back an empty array or a null with no error, so a renamed group, a typo in the name, or a node that has not entered the tree yet fails silently, somewhere later.
- **It says what it is.** A group with one member reads like a set, and invites code that loops over it or takes the first match.

### Cast once with `as` and a null guard

Cast when a value's type is genuinely dynamic: an `InputEvent` arriving in `_input`, a body handed to a collision callback, or any base-typed argument an engine callback passes in. When the code is looking something up, hold a typed reference instead.

`as` returns `null` when an object is not that type, so one cast does the type check and the conversion together. Checking with `is` and then casting names the type twice and runs two checks. A built-in type behaves differently: a failed `as` cast raises an error rather than returning `null`, so when a `Variant`'s type is not guaranteed, convert it with a constructor or a typed declaration instead ([Godot docs: static typing](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html)).

Before:

```gdscript
func _on_hitbox_body_entered(body: Node) -> void:
	if body is Enemy:
		var enemy := body as Enemy

		if _facing * enemy.velocity.x <= 0:
			return
		# ...
```

Preferred:

```gdscript
func _on_hitbox_body_entered(body: Node) -> void:
	var enemy := body as Enemy

	if enemy == null:
		return

	if _facing * enemy.velocity.x <= 0:
		return
	# ...
```

The guard returns early, so the rest of the function reads at one indent level.

A lookup is a different case: a node fetched with `get_node`, found by searching a group or a node's children, read through an untyped `get("member")`, or reached by walking up `get_parent()`. The type is known where the code is written, so a cast only hides a missing reference behind a null guard. Reach the node through a typed reference:

- **An `@export` wired in the scene.** The scene-wiring test checks it, so a missing wire fails loudly. See [`@export` for child nodes, not `@onready`](#export-for-child-nodes-not-onready) and [Every export is a scene wire](#every-export-is-a-scene-wire).
- **A reference held when the node is created.** The code that instances the node keeps it, or passes it down. See [No singleton groups](#no-singleton-groups).
- **The typed member itself,** declared on the class that owns it, so no `get("member")` is needed.

An export names one node. When the set itself is the contract, such as every `ShopItem` a scene places under a shop panel, derive it from the children with a typed filter instead of keeping an exported list that can drift: `items.assign(get_children().filter(func(child: Node) -> bool: return child is ShopItem))`.

Before:

```gdscript
func _attach_bar(enemy: Enemy) -> Node2D:
	var panel: StatusPanel = load(STATUS_PANEL_SCENE).instantiate()
	var health_bar: HealthBar = panel.get_node("HealthBar")
	health_bar.health = enemy.health
	# ...
```

Preferred, with `StatusPanel` exporting `health_bar` and the panel scene wiring it:

```gdscript
func _attach_bar(enemy: Enemy) -> Node2D:
	var panel: StatusPanel = load(STATUS_PANEL_SCENE).instantiate()

	panel.health_bar.health = enemy.health
	# ...
```

### `@abstract` for methods every subclass must provide

An `@abstract` method fails when the script parses, so a subclass that skips it is caught before the game runs. An `assert(false, "...must be overridden")` stub only complains when something calls it in a debug build, and it needs a dummy return value to satisfy the signature.

Before:

```gdscript
class_name DropZone
extends Area2D

func can_accept(_item: Item, _world_position: Vector2, _screen_position: Vector2) -> bool:
	assert(false, "DropZone.can_accept() must be overridden by subclass")

	return false
```

Preferred:

```gdscript
@abstract
class_name DropZone
extends Area2D

@abstract func can_accept(_item: Item, _world_position: Vector2, _screen_position: Vector2) -> bool
```

An abstract class cannot be attached to a node, so check that no scene uses the base script directly before you mark a class `@abstract`.

### Typed maths: `absf`, `signf`, `minf`, `maxf`, `clampf`, `maxi`

The typed functions take and return a concrete type, so the result keeps its type and the analyser can check the call. The plain `abs`, `min`, `max` and `clamp` take and return a `Variant`, and each one weakens the line around it.

Before:

```gdscript
var clamp_min: float = min(left_edge, right_edge)
var clamp_max: float = max(left_edge, right_edge)
global_position.x = clamp(global_position.x, clamp_min, clamp_max)
```

Preferred:

```gdscript
var clamp_min: float = minf(left_edge, right_edge)
var clamp_max: float = maxf(left_edge, right_edge)
global_position.x = clampf(global_position.x, clamp_min, clamp_max)
```

Use the `i` forms (`maxi`, `mini`, `clampi`) for integers.

### A small class or named enum for a record or a state

A dictionary keyed by strings turns a typo in a key into a quiet `null` at runtime, and every read needs a cast. A small inner class gives each field a name and a type, so the same typo is a parse error. When the data is a state, a named enum does the same job that a bare `int` cannot.

Before:

```gdscript
_samples.append({"time": now_ms, "position": sample_position})

while _samples.size() > 1:
	var oldest: Dictionary = _samples[0]

	if now_ms - float(oldest["time"]) > SAMPLE_WINDOW:
		_samples.remove_at(0)
	else:
		break
```

Preferred:

```gdscript
class Sample:
	var time := 0.0
	var position := Vector2.ZERO

var _samples: Array[Sample] = []

# ...
while _samples.size() > 1:
	var oldest: Sample = _samples[0]

	if now_ms - oldest.time > SAMPLE_WINDOW:
		_samples.remove_at(0)
	else:
		break
```

For a state, a function that returns `int` where a named enum already exists should return the enum:

```gdscript
func _derive_move_state(world_position: Vector2) -> int:
```

```gdscript
func _derive_move_state(world_position: Vector2) -> MoveState.State:
```

Keep the explicit values on any enum that is saved to disk, since those numbers are the save format.

### Let the engine drop connections when a node is freed

Godot removes a freed object's signal connections on its own. A node that connects to an autoload signal in `_ready` needs no `_exit_tree` to disconnect, because the node is the object that goes away, and the autoload carries on without it.

Before:

```gdscript
func _ready() -> void:
	_init_position_buffer()

	EnemyTracker.enemy_added.connect(_on_tracker_enemy_added)
	EnemyTracker.enemy_removed.connect(_on_tracker_enemy_removed)


func _exit_tree() -> void:
	EnemyTracker.enemy_added.disconnect(_on_tracker_enemy_added)
	EnemyTracker.enemy_removed.disconnect(_on_tracker_enemy_removed)
```

Preferred:

```gdscript
func _ready() -> void:
	_init_position_buffer()

	EnemyTracker.enemy_added.connect(_on_tracker_enemy_added)
	EnemyTracker.enemy_removed.connect(_on_tracker_enemy_removed)
```

Reparenting a node fires `_exit_tree` again without a second `_ready`, so a manual disconnect there drops a subscription the node still wants.

Keep an explicit disconnect for a node you track but do not own, such as an enemy you watch through `tree_exiting`. That node's lifetime is separate from yours, so you release the connection when you stop watching it.

### `&"..."` literals for actions and groups on per-frame paths

A `StringName` literal is built once and compared by pointer. A plain `String` is converted to a `StringName` on every call, which is wasted work in `_process`, `_physics_process` and anything they call. Input actions and group names take a `StringName` anyway, so the `&` prefix is the form they expect.

Before:

```gdscript
var direction := Input.get_axis("move_up", "move_down")
```

Preferred:

```gdscript
var direction := Input.get_axis(&"move_up", &"move_down")
```
