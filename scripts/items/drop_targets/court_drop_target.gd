class_name CourtDropTarget
extends DropTarget

## Raised as a thrown ball joins the rally.
signal throw_joined(ball: Ball)

## Raised as a joined throw stops easing, with why: eased, hit, bounced or left_play.
signal join_settled(ball: Ball, reason: String)

## Below this sideways speed a ball only bounces on the spot, so it takes the default serve.
const MIN_SIDEWAYS_SPEED := 1.0

## Below this alignment with its eased heading the ball has bounced, so the ease lets it go.
const BOUNCE_DOT := 0.98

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
	var base_speed: float
	var from_heading: Vector2
	var to_heading: Vector2
	var last_heading: Vector2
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
	var launch: Vector2 = _launch_velocity(ball.linear_velocity)
	var from_heading: Vector2 = (
		ball.linear_velocity.normalized() if launch == ball.linear_velocity else launch.normalized()
	)
	var joined: Ball = BallTracker.bring_into_play(
		ball.ball_key, ball.global_position, from_heading * throw_speed
	)
	var join := JoinEase.new()
	join.ball = joined
	join.from_speed = throw_speed
	join.rally_speed = joined.scaled_speed
	join.base_speed = joined.speed
	join.from_heading = from_heading
	join.to_heading = _rally_heading(launch)
	join.last_heading = from_heading
	joined.scaled_speed = throw_speed

	_easing.append(join)

	throw_joined.emit(joined)


func _interruption(join: JoinEase) -> String:
	if not join.ball.is_in_play():
		return "left_play"

	if not is_equal_approx(join.ball.speed, join.base_speed):
		return "hit"

	if join.ball.linear_velocity.normalized().dot(join.last_heading) < BOUNCE_DOT:
		return "bounced"

	return ""


# A falling throw levels out to the serve's angle, so it curves into the rally rather than snapping.
func _rally_heading(launch: Vector2) -> Vector2:
	var serve: Vector2 = BallManager.get_default_ball_launch_velocity()
	var serve_angle: float = atan2(absf(serve.y), absf(serve.x))

	if atan2(absf(launch.y), absf(launch.x)) <= serve_angle:
		return launch.normalized()

	return Vector2(signf(launch.x) * cos(serve_angle), signf(launch.y) * sin(serve_angle))


# A hit, a miss or a bounce sets the ball's own course, so the ease lets go of it.
func _ease_joined_throws(delta: float) -> void:
	var still_easing: Array[JoinEase] = []

	for join: JoinEase in _easing:
		if not is_instance_valid(join.ball):
			continue

		var interruption: String = _interruption(join)

		if interruption != "":
			join_settled.emit(join.ball, interruption)

			continue

		join.elapsed += delta

		var progress: float = minf(join.elapsed / join_ease_seconds, 1.0)
		var eased: float = 1.0 - (1.0 - progress) * (1.0 - progress)

		join.ball.scaled_speed = lerpf(join.from_speed, join.rally_speed, eased)
		join.last_heading = join.from_heading.slerp(join.to_heading, eased)
		join.ball.linear_velocity = join.last_heading * join.ball.scaled_speed

		if progress < 1.0:
			still_easing.append(join)
		else:
			join.ball.refresh_scaled_speed()

			join_settled.emit(join.ball, "eased")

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
