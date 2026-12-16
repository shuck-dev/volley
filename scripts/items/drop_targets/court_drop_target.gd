class_name CourtDropTarget
extends DropTarget

## Below this sideways speed a ball takes the default serve.
const MIN_SIDEWAYS_SPEED := 1.0

## How far inside the edge a fast release still counts as a throw.
@export var throw_entry_depth := 200.0

## The hand speed, in pixels per second, that makes a release near the edge a throw.
@export var throw_entry_speed := 600.0

## Seconds a caught throw takes to ease into the rally.
@export var join_ease_seconds := 0.4

var _middle_offsets: Dictionary[Ball, float] = {}


func _physics_process(_delta: float) -> void:
	var offsets: Dictionary[Ball, float] = {}

	for ball: Ball in BallTracker.get_balls():
		if not ball.throw.is_in_flight():
			continue

		var offset: float = ball.global_position.x - global_position.x

		if _has_crossed_middle(ball, offset):
			_catch_thrown_ball(ball)
		else:
			offsets[ball] = offset

	_middle_offsets = offsets


func can_accept(item: HeldBall, world_position: Vector2, _screen_position: Vector2) -> bool:
	if not contains_point(world_position):
		return false

	# A refused throw falls to the venue floor, so Sam never levitates past his capacity.
	if not item.is_temporary() and LevitationCapacity.is_full(0):
		return false

	return _projection_clear(world_position, item.collision_shape())


func accept(item: HeldBall, world_position: Vector2, gesture_velocity: Vector2) -> bool:
	if not item.is_temporary() and _is_flicked_in(world_position, gesture_velocity):
		item.release_at_rest(world_position, gesture_velocity)

		return true

	item.put_into_play(world_position, _launch_velocity(gesture_velocity))

	return true


func _is_flicked_in(world_position: Vector2, gesture_velocity: Vector2) -> bool:
	if absf(gesture_velocity.x) < throw_entry_speed:
		return false

	var collision_shape: CollisionShape2D = _get_collision_shape()
	var rectangle: Rect2 = (collision_shape.shape as RectangleShape2D).get_rect()
	var local_x: float = collision_shape.to_local(world_position).x
	var depth: float = (
		local_x - rectangle.position.x if gesture_velocity.x > 0.0 else rectangle.end.x - local_x
	)

	return depth <= throw_entry_depth


func _has_crossed_middle(ball: Ball, offset: float) -> bool:
	if not _middle_offsets.has(ball):
		return false

	var previous: float = _middle_offsets[ball]

	return previous != offset and previous * offset <= 0.0


func _catch_thrown_ball(ball: Ball) -> void:
	ball.throw.stop()

	if LevitationCapacity.is_full(0):
		return

	var launch: Vector2 = _launch_velocity(ball.linear_velocity)
	var from_heading: Vector2 = (
		ball.linear_velocity.normalized() if launch == ball.linear_velocity else launch.normalized()
	)
	var joined: Ball = BallTracker.bring_into_play(
		ball.ball_key, ball.global_position, from_heading * ball.linear_velocity.length()
	)

	joined.throw.ease_into_rally(_rally_heading(launch), join_ease_seconds)


# Levelling a steep fall to the serve's angle curves it into the rally instead of snapping.
func _rally_heading(launch: Vector2) -> Vector2:
	var serve: Vector2 = BallManager.get_default_ball_launch_velocity()
	var serve_angle: float = atan2(absf(serve.y), absf(serve.x))

	if atan2(absf(launch.y), absf(launch.x)) <= serve_angle:
		return launch.normalized()

	return Vector2(signf(launch.x) * cos(serve_angle), signf(launch.y) * sin(serve_angle))


# A rally keeps its heading, so a steep one would drop short of the far side.
func _launch_velocity(velocity: Vector2) -> Vector2:
	if absf(velocity.x) < MIN_SIDEWAYS_SPEED:
		return BallManager.get_default_ball_launch_velocity()

	var steepest: float = deg_to_rad(GameRules.paddle.paddle_return_angle_max_degrees)

	if atan2(absf(velocity.y), absf(velocity.x)) <= steepest:
		return velocity

	var heading := Vector2(signf(velocity.x) * cos(steepest), signf(velocity.y) * sin(steepest))

	return heading * velocity.length()
