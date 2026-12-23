## Walks the dog about the court floor and back to its rest point, drawing it smaller further back.

class_name Walker
extends Node

## The node that moves.
@export var body: Node2D

## The walk, run and carry animations.
@export var sprite: AnimatedSprite2D

## The balls in the mouth, which turn and bob with the walk.
@export var carried: CarriedBalls

@export_group("Movement")
## How far the carried ball rises and falls with the walk, in the dog's own pixels.
@export var bob_amplitude: float = 0.8

## How fast the dog walks, in pixels per second.
@export var walk_speed: float = 220.0

## How much faster than its walk the dog runs while it is after a ball.
@export var run_speed_scale: float = 1.75

## How close the dog walks to a ball, a drop-off or its rest point before it stops.
@export var reach: float = 12.0

@export_group("Depth")
## How small the dog draws at its rest point, as a share of its size on the court floor.
@export var rest_scale: float = 0.55

## The layer the dog draws on at the back, behind the other placed items.
@export var rest_z_index: int = -2

## How far to its rest point the dog starts to draw behind the placed items, as a share of the way.
@export_range(0.0, 1.0) var behind_depth: float = 0.8

var _home: Vector2
var _facing: float = 1.0
var _standing_scale: Vector2
var _standing_z_index: int


func _ready() -> void:
	_home = body.global_position
	_standing_scale = body.scale
	_standing_z_index = body.z_index


func _physics_process(_delta: float) -> void:
	var depth: float = depth_at(body.global_position.y, BallTracker.get_floor_top(), _home.y)

	body.scale = _standing_scale * lerpf(1.0, rest_scale, depth)
	body.z_index = rest_z_index if depth >= behind_depth else _standing_z_index


## How far back [param height] lies, from 0 at [param front] to 1 at [param back], all world y.
static func depth_at(height: float, front: float, back: float) -> float:
	if is_equal_approx(front, back):
		return 0.0

	return clampf(inverse_lerp(front, back, height), 0.0, 1.0)


## Steps along the court floor towards [param target_x], and returns true once within reach of it.
func walk_to(target_x: float, delta: float) -> bool:
	_face(target_x - body.global_position.x)

	return _step_to(target_x, _speed() * delta)


## Runs until the mouth is over [param ball_x], and returns true once it is within reach.
func reach_for(ball_x: float, delta: float) -> bool:
	# Facing the ball, never the standoff it implies, or the two chase each other frame to frame.
	_face(ball_x - body.global_position.x)

	return _step_to(_foot_x_for_mouth_over(ball_x), _speed() * run_speed_scale * delta)


## Steps towards the rest point, and returns true once within reach of it.
func walk_home(delta: float) -> bool:
	var to_home: Vector2 = _home - body.global_position

	if to_home.length() <= reach:
		return true

	_face(to_home.x)
	sprite.play(&"walk")

	body.global_position = body.global_position.move_toward(_home, walk_speed * delta)

	return false


## How far the dog stands from where its mouth would be over [param ball_x], in pixels.
func stray_from(ball_x: float) -> float:
	return absf(_foot_x_for_mouth_over(ball_x) - body.global_position.x)


func _step_to(target_x: float, distance: float) -> bool:
	var target := Vector2(target_x, BallTracker.get_floor_top())

	if body.global_position.distance_to(target) <= reach:
		return true

	sprite.play(&"run" if carried.is_empty() else &"carry_walk")

	body.global_position = body.global_position.move_toward(target, distance)

	return false


func _foot_x_for_mouth_over(ball_x: float) -> float:
	return ball_x - carried.mouth_reach() * _facing


func _face(direction: float) -> void:
	if is_zero_approx(direction):
		return

	_facing = signf(direction)
	sprite.flip_h = _facing < 0.0

	carried.place(_facing, _bob())


# The head holds one height for a whole frame, so the ball steps with the frame instead of sliding.
func _bob() -> float:
	return -bob_amplitude if sprite.frame % 2 == 0 else bob_amplitude


func _speed() -> float:
	return walk_speed * (1.0 + UpgradeManager.get_bonus(UpgradeManager.DOG_SPEED_KEY))
