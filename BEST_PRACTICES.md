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
## How far the node swings each way when a click cannot buy.
@export var shake_distance := 6.0

## Length of the whole shake, in seconds.
@export var shake_duration := 0.24
```

For a shared set:

```gdscript
class_name TimeoutConfig
extends Resource

@export var descent_speed := 1200.0
@export var walk_duration_seconds := 0.6
@export var equip_pose_offset_x := -192.0
```

The script holds the defaults; the `.tres` holds whatever values are in play. Designers and contributors can tune values without touching the source.

A useful diagnostic: count the degrees of freedom. If most of the resource's fields are exercised by the live use cases, it earns its `Resource`. If only one or two ever vary, the `Resource` is premature: use a group or loose exports.

### An `@export` for a tuned value, a `const` for a fixed one

A value tuned by eye or by play is an `@export`, never a `const`. A `const` holds only a value nothing should tune. That is a value other code relies on, such as a sweep angle two scripts share, or a fixed fact, such as a slot count the save format depends on.

Name each `@export_group` after the part it shapes: Face, Hand, Spark. The engine names its own groups the same way (Transform, Texture, Collision). A catch-all such as Look, Looks or Appearance names no part.

```gdscript
@export_group("Hand")
@export var hand_length := 48.0

@export_group("Spark")
@export var spark_count := 8
```

A group holds at most five exports. Past five, split it by part. The ungrouped exports at the top of a script, before the first group, count as one group too. Node wiring and the like sit there.

`.ci/gdscript/check_export_groups.py` enforces the count and the catch-all names, in the pre-commit hook and the CI lint job. A subgroup or category starts a new counted group, and an empty group name returns to the ungrouped exports.

### A `Resource` answers questions about its own fields

A `Resource` may hold pure methods: they read its own fields, take any outside state as arguments, and return an answer. `UpgradeDefinition.can_buy_at` in `scripts/upgrades/upgrade_definition.gd` takes the owned level, the required level and the soul balance, so the definition never reaches for them.

```gdscript
## Whether the next level can be bought from owned_level with the given soul balance.
func can_buy_at(owned_level: int, required_level: int, soul_balance: int) -> bool:
	if not is_unlocked_by(required_level) or is_maxed_at(owned_level):
		return false

	return soul_balance >= get_next_cost_at(owned_level)
```

Anything beyond pure methods needs a greater architecture. Nodes, managers or `RefCounted` systems own strategy objects, actions on the game, autoload and scene-tree reads, game signals and runtime state.

Treat a loaded `Resource` as read-only. `load()` and `preload()` hand every holder the same cached instance, so a write reaches all of them ([Godot docs: Godot interfaces](https://docs.godotengine.org/en/stable/tutorials/best_practices/godot_interfaces.html)). Call `duplicate()` first when a copy needs its own state.

## GDScript

### `@export` for child nodes, not `@onready`

Wire child node references through `@export var name: NodeType` (or `@export var name: NodePath`) rather than `@onready var name = $Path`. Exports survive scene renames, fail loudly when the wire breaks, and show the dependency in the inspector, all of which save time the next time someone reorganises a scene.

```gdscript
@export var hit_sound: ImpactSound
@export var collision: CollisionShape2D
```

`@onready` exists in GDScript for deferring evaluation of an arbitrary expression until the node enters the tree, beyond simply caching child references. Something like `@onready var damage = base_damage * difficulty_multiplier` waits for dependencies to populate. That use case is what `@onready` was designed for, and `@export` cannot replace it.

The project has no `@onready` in production code today, including the deferred-computation case, so you should not need to add one. If you find a case where `@export` genuinely cannot cover the dependency, flag it in the PR thread and we will sort it out together.

### Every export is a scene wire

An `@export` node or resource reference is a promise that the scene wires it. A null one means the wire is missing, and `tests/smoke/test_scene_wiring.gd` fails on it: the test instantiates every root scene and reports each exported node or resource that is still null outside an optional group.

When code assigns a reference at runtime instead of the scene, declare a plain `var`. The court gives its autoplay controller the paddle it spawns, and the dev HUD hands each overlay the sprite or hitbox it draws. Those are injections, not scene wires, so an `@export` on them would make a null export ambiguous.

A reference the scene may legitimately leave empty goes in `@export_group("Optional")`. Put that group last in the export list so it needs no closing reset.

```gdscript
@export var racket_hitbox: RacketHitbox
@export var ground_ray: RayCast2D

## Absent on partner paddles, which have no early-swing zone.
@export_group("Optional")
@export var swing_zone: Area2D
```

### One owner per piece of scene geometry

Each piece of scene geometry has one owner node, and logic works on plain values built from that owner. The court floor's collider owns the floor height: `Court` reads its top edge, and everything else derives from that value plus a named offset. Nothing takes a height from a second hand-placed marker, because moving the collider would then leave the marker behind. A marker that remains carries only what no node owns, such as the x of a spawn column. Godot's physics server follows the same pattern, working on plain data that the owning node builds and pushes.

### A new ball rule goes outside `ball.gd`

Every hit, miss and contact reaches `Ball`, so new rules tend to pile up there. Give a new rule the first home that fits:

1. **Another object's concern**, such as a reward: that object, listening to a ball signal.
2. **The play state, or how the body is set up**: `Ball` itself.
3. **Something every ball keeps between frames**: a `RefCounted` class, such as `BallMiss`.
4. **Something drawn or heard**: a child node, such as `BallShake`.
5. **Something one ball type does differently**: a hook that type overrides, such as `_intercepts_miss()`.

### No singleton groups

A node group holds a set: nodes that code acts on together. `drop_targets` is one. Every drop target joins it, and the drag controller asks each member whether it accepts a release, then picks the winner.

A singleton group is a group with exactly one member, used to find that node from anywhere in the tree. Reach a single node through a direct reference instead:

- **In the same scene,** wire an `@export`. The scene wiring test, described in [Every export is a scene wire](#every-export-is-a-scene-wire), fails on a missing wire.
- **Across scenes, or for a node created at runtime,** the parent that instances the node passes the reference down, through a call such as `setup(court)` that asserts its argument.
- **To tell a distant node that something happened,** emit a signal, and the parent that holds both ends connects them. Signals travel up the tree, calls travel down.
- **For a tool that outlives scenes,** such as the dev HUD, watch `node_added` for the type it needs, and drop the reference on that node's `tree_exiting`.

Why a direct reference wins:

- **The dependency is visible.** An `@export` shows in the inspector and in the scene file, and a `setup` call shows at the call site, so the dependency is explicit and easy to search for. A group is visible to the whole tree, so any script can reach into it, and the lookup hides the dependency inside a function body until it breaks.
- **It fails at the source.** A missing `@export` fails the scene wiring test, and an asserted `setup` argument stops a debug run the moment it is null. A group lookup that finds nothing hands back an empty array or a null with no error, so a renamed group, a typo in the name, or a node that has not entered the tree yet fails silently, somewhere later.
- **It says what it is.** A group with one member reads like a set, and invites code that loops over it or takes the first match.

`.ci/gdscript/check_singleton_groups.py` enforces this by rejecting `get_first_node_in_group`, in the pre-commit hook and the CI lint job.

### Hand placed items their references through a link node

When one spawner places items of many kinds, and only some of them need a reference from it, give those item scenes a link node: a small child whose script holds the references and takes them through an asserted `setup`. The item wires the link as an `@export` and reads the references off it. The spawner finds the link with a typed search of the item's direct children and fills it when there is one, so it never casts to each item type. That search is the one lookup [Cast once with `as` and a null guard](#cast-once-with-as-and-a-null-guard) allows, because whether an item carries a link varies with the upgrade the item belongs to, so the spawner has no typed reference to hold.

`VenueItemPlacer` places the scene of every owned upgrade in the venue. The feeder carries a `PlacementLink`, which the placer fills with the drag controller and the court centre. A jukebox needs nothing from the venue, so it would carry no link and the placer would skip it.

Why a link node:

- **GDScript has no interfaces.** The `trait` keyword is reserved but not implemented in 4.7 ([Godot proposals: Add a Trait system for GDScript](https://github.com/godotengine/godot-proposals/issues/6416)), and an item's class already extends its own base, such as `DropTarget`, so a shared base class cannot carry the contract.
- **The spawner stays closed.** A new item that needs the references adds a link to its scene, and the spawner does not change.
- **The references stay typed.** The link declares each one, so the item reads them without `has_method` or an untyped call.

### Cast once with `as` and a null guard

Cast when a value's type is genuinely dynamic: an `InputEvent` arriving in `_input`, a body handed to a collision callback, or any base-typed argument an engine callback passes in. When the code is looking something up, hold a typed reference instead.

`as` returns `null` when an object is not that type, so one cast does the type check and the conversion together. Checking with `is` and then casting names the type twice and runs two checks. A built-in type behaves differently: a failed `as` cast raises an error rather than returning `null`, so when a `Variant`'s type is not guaranteed, convert it with a constructor or a typed declaration instead ([Godot docs: static typing](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html)).

Before, from `scripts/entities/paddle.gd`:

```gdscript
func _on_racket_body_entered(body: Node) -> void:
	if body is Ball:
		var ball := body as Ball

		if _lane_x * ball.linear_velocity.x <= 0:
			return
		# ...
```

Preferred:

```gdscript
func _on_racket_body_entered(body: Node) -> void:
	var ball := body as Ball

	if ball == null:
		return

	if _lane_x * ball.linear_velocity.x <= 0:
		return
	# ...
```

The guard returns early, so the rest of the function reads at one indent level.

A lookup is a different case: a node fetched with `get_node`, found by searching a group or a node's children, read through an untyped `get("member")`, or reached by walking up `get_parent()`. The type is known where the code is written, so a cast only hides a missing reference behind a null guard. Reach the node through a typed reference:

- **An `@export` wired in the scene.** The scene-wiring test checks it, so a missing wire fails loudly. See [`@export` for child nodes, not `@onready`](#export-for-child-nodes-not-onready) and [Every export is a scene wire](#every-export-is-a-scene-wire).
- **A reference held when the node is created.** The code that instances the node keeps it, or passes it down. See [No singleton groups](#no-singleton-groups).
- **The typed member itself,** declared on the class that owns it, so no `get("member")` is needed.

An export names one node. When the set itself is the contract, such as every `UpgradeNode` a scene places under the upgrade board, derive it from the children with a typed filter instead of keeping an exported list that can drift: `nodes.assign(get_children().filter(func(child: Node) -> bool: return child is UpgradeNode))`.

Before, from `scripts/dev/dev_hud.gd`:

```gdscript
func _attach_overlay(paddle: Paddle) -> Node2D:
	var overlay: DevOverlay = load(PADDLE_DEV_OVERLAY_SCENE).instantiate()
	var racket_collider: RacketColliderOverlay = overlay.get_node("RacketColliderOverlay")
	racket_collider.racket_hitbox = paddle.racket_hitbox
	# ...
```

Preferred, with `DevOverlay` exporting `racket_collider` and the overlay scene wiring it:

```gdscript
func _attach_overlay(paddle: Paddle) -> Node2D:
	var overlay: DevOverlay = load(PADDLE_DEV_OVERLAY_SCENE).instantiate()

	overlay.racket_collider.racket_hitbox = paddle.racket_hitbox
	# ...
```

### `@abstract` for methods every subclass must provide

An `@abstract` method fails when the script parses, so a subclass that skips it is caught before the game runs. An `assert(false, "...must be overridden")` stub only complains when something calls it in a debug build, and it needs a dummy return value to satisfy the signature.

Before, from `scripts/items/drop_targets/drop_target.gd`:

```gdscript
class_name DropTarget
extends Area2D

func can_accept(_item: HeldBall, _world_position: Vector2, _screen_position: Vector2) -> bool:
	assert(false, "DropTarget.can_accept() must be overridden by subclass")

	return false
```

Preferred:

```gdscript
@abstract class_name DropTarget
extends Area2D

@abstract func can_accept(_item: HeldBall, _world_position: Vector2, _screen_position: Vector2) -> bool
```

An abstract class cannot be attached to a node, so check that no scene uses the base script directly before you mark a class `@abstract`.

### Typed maths: `absf`, `signf`, `minf`, `maxf`, `clampf`, `maxi`

The typed functions take and return a concrete type, so the result keeps its type and the analyser can check the call. The plain `abs`, `min`, `max` and `clamp` take and return a `Variant`, and each one weakens the line around it.

Before, from `scripts/core/venue/venue_camera.gd`:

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

Before, from `scripts/items/drag/item_drag_controller.gd`:

```gdscript
_cursor_samples.append({"time": now_ms, "position": sample_position})

while _cursor_samples.size() > 1:
	var oldest: Dictionary = _cursor_samples[0]

	if now_ms - float(oldest["time"]) > CURSOR_SAMPLE_WINDOW:
		_cursor_samples.remove_at(0)
	else:
		break
```

Preferred, in the style of `RescueState` in `scripts/entities/ball/comeback_ball.gd`:

```gdscript
class CursorSample:
	var time := 0.0
	var position := Vector2.ZERO

var _cursor_samples: Array[CursorSample] = []

# ...
while _cursor_samples.size() > 1:
	var oldest: CursorSample = _cursor_samples[0]

	if now_ms - oldest.time > CURSOR_SAMPLE_WINDOW:
		_cursor_samples.remove_at(0)
	else:
		break
```

For a state, the same file passes `int` where `CursorState.State` already exists:

```gdscript
func _derive_cursor_state(world_position: Vector2) -> int:
```

```gdscript
func _derive_cursor_state(world_position: Vector2) -> CursorState.State:
```

Keep the explicit values on any enum that is saved to disk, since those numbers are the save format.

### Let the engine drop connections when a node is freed

Godot removes a freed object's signal connections on its own. A node that connects to an autoload signal in `_ready` needs no `_exit_tree` to disconnect, because the node is the object that goes away, and the autoload carries on without it.

Before, from `scripts/core/paddle/ai/paddle_ai_controller.gd`:

```gdscript
func _ready() -> void:
	BallTracker.ball_added.connect(_on_tracker_ball_added)
	BallTracker.ball_removed.connect(_on_tracker_ball_removed)


func _exit_tree() -> void:
	BallTracker.ball_added.disconnect(_on_tracker_ball_added)
	BallTracker.ball_removed.disconnect(_on_tracker_ball_removed)
```

Preferred:

```gdscript
func _ready() -> void:
	BallTracker.ball_added.connect(_on_tracker_ball_added)
	BallTracker.ball_removed.connect(_on_tracker_ball_removed)
```

Reparenting a node fires `_exit_tree` again without a second `_ready`, so a manual disconnect there drops a subscription the node still wants.

Keep an explicit disconnect for a node you track but do not own, such as a ball you watch through `tree_exiting`. That node's lifetime is separate from yours, so you release the connection when you stop watching it.

### Read state on ready, not from a deferred signal

A node that shows state reads it in `_ready` and connects to the signal for later changes. An autoload's `_ready` runs before any scene node's, and a child's runs before its parent's, so a signal sent at start-up can go out before its listener has connected. Deferring the signal hides that order instead of removing it.

Before, from `scripts/progression/progression_manager.gd`, which held the offer back until the recruit panel had connected:

```gdscript
partner_recruit_available.emit.call_deferred(partner)
```

Preferred, in `scripts/court/recruit_panel.gd`:

```gdscript
func _ready() -> void:
	visible = false
	# ...
	ProgressionManager.partner_recruit_available.connect(_on_partner_recruit_available)
	# ...

	for partner in ProgressionManager.get_open_recruit_offers():
		_on_partner_recruit_available(partner)
```

Keep `call_deferred` for a change the engine refuses at that moment, such as adding a physics body inside a collision callback. `scripts/entities/ball/goop_ball.gd` spawns its child ball this way. `queue_free` needs no defer, because it already waits for the frame to end.

### `&"..."` literals for actions and groups on per-frame paths

A `StringName` literal is built once and compared by pointer. A plain `String` is converted to a `StringName` on every call, which is wasted work in `_process`, `_physics_process` and anything they call. Input actions and group names take a `StringName` anyway, so the `&` prefix is the form they expect.

`scripts/core/venue/venue_camera.gd` already does this:

```gdscript
var direction: float = Input.get_axis(&"camera_left", &"camera_right")
```

Before, from `scripts/entities/player_paddle.gd`:

```gdscript
var direction := Input.get_axis("paddle_up", "paddle_down")
```

Preferred:

```gdscript
var direction := Input.get_axis(&"paddle_up", &"paddle_down")
```
