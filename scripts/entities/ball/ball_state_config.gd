## Per-PlayState physics and collision config.
## Ordering-sensitive steps stay imperative around apply().

class_name BallStateConfig
extends Resource

## If true, the body is frozen in place, out of physics integration and collision response.
@export var freeze: bool = false

## Multiplier on world gravity for this body, 0 for none and 1 for full.
@export var gravity_scale: float = 0.0

## Friction and bounce profile for collisions, where null disables material-driven response.
@export var physics_material_override: PhysicsMaterial

## Linear damping coefficient applied to the body, 0 for none.
@export var linear_damp: float = 0.0

@export_group("Collision")
## Bitmask of layers the body lives on, 0 for none.
@export_flags_2d_physics var collision_layer: int = 1

## Bitmask of layers the body scans for collisions, 0 for none.
@export_flags_2d_physics var collision_mask: int = 1


## Puts [param body] into this state's physics setup.
func apply(body: RigidBody2D) -> void:
	body.freeze = freeze
	body.collision_layer = collision_layer
	body.collision_mask = collision_mask
	body.gravity_scale = gravity_scale
	body.physics_material_override = physics_material_override
	body.linear_damp = linear_damp
