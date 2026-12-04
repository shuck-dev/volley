# Best Practices

These are the design calls that keep Volley! code easy to change. [`CODE_STYLE.md`](CODE_STYLE.md) covers how the code reads; this file covers how it is put together. Reviewers check these, since no tool can.

If a practice here feels wrong for your situation, open the PR and we will work it out.

## All code

### Tunables are named

A number or string that might want tuning is named rather than buried in an expression: a named constant in a script, a workflow variable (`env:`) in a workflow. In GDScript the named value lives in data, as "Tunables live in data" describes.

## GDScript

### `@export` for child nodes, not `@onready`

Wire child node references through `@export var name: NodeType` (or `@export var name: NodePath`) rather than `@onready var name = $Path`. Exports survive scene renames, fail loudly when the wire breaks, and show the dependency in the inspector, all of which save time the next time someone reorganises a scene.

```gdscript
@export var hit_sound: AudioStreamPlayer
@export var collision: CollisionShape2D
```

`@onready` exists in GDScript for deferring evaluation of an arbitrary expression until the node enters the tree, beyond simply caching child references. Something like `@onready var damage = base_damage * difficulty_multiplier` waits for dependencies to populate. That use case is what `@onready` was designed for, and `@export` cannot replace it.

The project has no `@onready` in production code today, including the deferred-computation case, so you should not need to add one. If you find a case where `@export` genuinely cannot cover the dependency, flag it in the PR thread and we will sort it out together.

### No singleton groups

A node group holds a set: nodes that code acts on together. `drop_targets` is one. Every drop target joins it, and the drag controller asks each member whether it accepts a release, then picks the winner.

A singleton group is a group with exactly one member, used to find that node from anywhere in the tree. Reach a single node through a direct reference instead:

- **In the same scene,** wire an `@export` and check it with `assert(node != null)` in `_ready`, so a broken wire stops a debug run at the source.
- **Across scenes, or for a node created at runtime,** the parent that instances the node passes the reference down, through a call such as `setup(court)` that asserts its argument.
- **To tell a distant node that something happened,** emit a signal, and the parent that holds both ends connects them. Signals travel up the tree, calls travel down.
- **For a tool that outlives scenes,** such as the dev HUD, watch `node_added` for the type it needs, and drop the reference on that node's `tree_exiting`.

Why a direct reference wins:

- **The dependency is visible.** An `@export` shows in the inspector and in the scene file, and a `setup` call shows at the call site, so the dependency is explicit and easy to search for. A group is visible to the whole tree, so any script can reach into it, and the lookup hides the dependency inside a function body until it breaks.
- **It fails at the source.** An asserted reference stops a debug run the moment it is missing. A group lookup that finds nothing hands back an empty array or a null with no error, so a renamed group, a typo in the name, or a node that has not entered the tree yet fails silently, somewhere later.
- **It says what it is.** A group with one member reads like a set, and invites code that loops over it or takes the first match.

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

### `Resource` subclass when a cluster forms

You will notice when you are reaching for the third related `@export` on a node that the values clearly belong together: a movement profile, a visual style block, an item definition. That is the moment to promote them to a `Resource` subclass and store the values in a `.tres`. Loose exports work for one or two values; once a cluster forms, they tend to scatter what should travel together.

A useful diagnostic: count the degrees of freedom. If most of the resource's fields are exercised by the live use cases, it earns its `Resource`. If only one or two ever vary, the cluster is premature, and keeping them as loose exports is the kinder call.
