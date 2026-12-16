class_name CourtDropTarget
extends DropTarget

## Below this sideways speed a ball only bounces on the spot, so it takes the default serve.
const MIN_SIDEWAYS_SPEED := 1.0

## How far inside the court edge a flick let go still counts as thrown in from outside.
@export var throw_entry_depth := 200.0

## The least sideways hand speed, in pixels per second, that makes a release near the edge a throw.
@export var throw_entry_speed := 600.0

## Seconds a caught throw takes to ease from its own speed to the rally's.
@export var join_ease_seconds := 0.4

var _middle_offsets: Dictionary[Ball, float] = {}
var _easing: Array[JoinEase] = []


class JoinEase:
	var ball: Ball
	var from_speed: float
	var rally_speed: float
	var elapsed := 0.0


# A thrown ball leaves the hand outside the court, so only its flight can bring it into play.
func _physics_process(delta: float) -> void:
	_ease_joined_throws(delta)

	var offsets: Dictionary[Ball, float] = {}

	for ball: Ball in BallTracker.get_balls():
		if not ball.is_thrown:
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


# A flick that overshoots the edge it came in by is still a throw, so it joins at mid-court.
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


# A throw joins on the frame it crosses mid-court, from either side.
func _has_crossed_middle(ball: Ball, offset: float) -> bool:
	if not _middle_offsets.has(ball):
		return false

	var previous: float = _middle_offsets[ball]

	return previous != offset and previous * offset <= 0.0


func _catch_thrown_ball(ball: Ball) -> void:
	ball.is_thrown = false

	if LevitationCapacity.is_full(0):
		return

	var throw_speed: float = minf(ball.linear_velocity.length(), ball.ball_world_max_speed)
	var joined: Ball = BallTracker.bring_into_play(
		ball.ball_key, ball.global_position, _launch_velocity(ball.linear_velocity)
	)
	var ease := JoinEase.new()
	ease.ball = joined
	ease.from_speed = throw_speed
	ease.rally_speed = joined.speed
	joined.scaled_speed = throw_speed

	_easing.append(ease)


# A hit or a miss sets the ball's own speed, so the ease lets go of it.
func _ease_joined_throws(delta: float) -> void:
	var still_easing: Array[JoinEase] = []

	for ease: JoinEase in _easing:
		if not is_instance_valid(ease.ball) or not ease.ball.is_in_play():
			continue

		if not is_equal_approx(ease.ball.speed, ease.rally_speed):
			continue

		ease.elapsed += delta

		var progress: float = minf(ease.elapsed / join_ease_seconds, 1.0)
		var eased: float = 1.0 - (1.0 - progress) * (1.0 - progress)

		ease.ball.scaled_speed = lerpf(ease.from_speed, ease.rally_speed, eased)

		if progress < 1.0:
			still_easing.append(ease)

	_easing = still_easing


# A rally holds the ball's heading, so a steep one would fall short of the far side.
func _launch_velocity(velocity: Vector2) -> Vector2:
	if absf(velocity.x) < MIN_SIDEWAYS_SPEED:
		return BallManager.get_default_ball_launch_velocity()

	var steepest: float = deg_to_rad(GameRules.paddle.paddle_return_angle_max_degrees)

	if atan2(absf(velocity.y), absf(velocity.x)) <= steepest:
		return velocity

	var heading := Vector2(signf(velocity.x) * cos(steepest), signf(velocity.y) * sin(steepest))

	return heading * velocity.length()
