## Takes balls released or thrown onto the court.

class_name CourtDropTarget
extends DropTarget

## Sideways speed in pixels per second below which a ball takes the default serve.
const MIN_SIDEWAYS_SPEED := 1.0


func _physics_process(_delta: float) -> void:
	for ball: Ball in BallTracker.get_balls():
		if ball.throw.is_in_flight() and contains_point(ball.global_position):
			_catch_thrown_ball(ball)


## Accepts a release inside the court with clear space, but not an owned ball at full capacity.
func can_accept(item: HeldBall, world_position: Vector2, _screen_position: Vector2) -> bool:
	if not contains_point(world_position):
		return false

	# A refused throw falls to the venue floor, so Sam never levitates past his capacity.
	if not item.is_temporary() and LevitationCapacity.is_full(0):
		return false

	return _projection_clear(world_position, item.collision_shape())


## Launches a temporary ball into play or catches an owned one, and always takes the item.
func accept(item: HeldBall, world_position: Vector2, gesture_velocity: Vector2) -> bool:
	if item.is_temporary():
		item.put_into_play(world_position, _launch_velocity(gesture_velocity))

		return true

	_catch_thrown_ball(item.release_at_rest(world_position, gesture_velocity))

	return true


func _catch_thrown_ball(ball: Ball) -> void:
	ball.throw.stop()

	if LevitationCapacity.is_full(0):
		return

	# A ball still moving sideways keeps its own course, so the ease curves it from where it flies.
	var entry: Vector2 = (
		ball.linear_velocity
		if _has_sideways_speed(ball.linear_velocity)
		else BallManager.get_serve_velocity()
	)

	BallTracker.bring_into_play(ball.ball_key, ball.global_position, entry)

	ball.throw.ease_into_rally(_rally_heading(entry), global_position.x)


# A rising ball keeps its heading for the arc to bend, and a steep fall levels to the serve's angle.
func _rally_heading(entry: Vector2) -> Vector2:
	if entry.y < 0.0:
		return entry.normalized()

	var serve: Vector2 = BallManager.get_serve_velocity()
	var serve_degrees: float = rad_to_deg(atan2(absf(serve.y), absf(serve.x)))

	return PaddleBounceMath.limit_steepness(entry, serve_degrees).normalized()


# A rally keeps its heading, so a steep one would drop short of the far side.
func _launch_velocity(velocity: Vector2) -> Vector2:
	if not _has_sideways_speed(velocity):
		return BallManager.get_serve_velocity()

	return PaddleBounceMath.limit_steepness(
		velocity, GameRules.PADDLE.paddle_return_angle_max_degrees
	)


func _has_sideways_speed(velocity: Vector2) -> bool:
	return absf(velocity.x) >= MIN_SIDEWAYS_SPEED
