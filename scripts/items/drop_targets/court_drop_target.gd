class_name CourtDropTarget
extends DropTarget

## Below this sideways speed a ball takes the default serve.
const MIN_SIDEWAYS_SPEED := 1.0


func _physics_process(_delta: float) -> void:
	for ball: Ball in BallTracker.get_balls():
		if ball.throw.is_in_flight() and contains_point(ball.global_position):
			_catch_thrown_ball(ball)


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
	if absf(gesture_velocity.x) < GameRules.throw.entry_speed:
		return false

	var rectangle: Rect2 = _local_rect()
	var local_x: float = _to_local(world_position).x
	var depth: float = (
		local_x - rectangle.position.x if gesture_velocity.x > 0.0 else rectangle.end.x - local_x
	)

	return depth <= GameRules.throw.entry_depth


# Caught as it starts to fall, a short throw eases into play in the air rather than on its bounce.
func _catch_thrown_ball(ball: Ball) -> void:
	ball.throw.stop()

	if LevitationCapacity.is_full(0):
		return

	var launch: Vector2 = _launch_velocity(ball.linear_velocity)

	# A ball still moving sideways keeps its own course, so the ease curves it from where it flies.
	var entry: Vector2 = (
		ball.linear_velocity if _has_sideways_speed(ball.linear_velocity) else launch
	)

	BallTracker.bring_into_play(ball.ball_key, ball.global_position, entry)

	ball.throw.ease_into_rally(_rally_heading(launch), global_position.x)


# Levelling a steep fall to the serve's angle curves it into the rally instead of snapping.
func _rally_heading(launch: Vector2) -> Vector2:
	var serve: Vector2 = BallManager.get_default_ball_launch_velocity()
	var serve_degrees: float = rad_to_deg(atan2(absf(serve.y), absf(serve.x)))

	return PaddleBounceMath.limit_steepness(launch, serve_degrees).normalized()


# A rally keeps its heading, so a steep one would drop short of the far side.
func _launch_velocity(velocity: Vector2) -> Vector2:
	if not _has_sideways_speed(velocity):
		return BallManager.get_default_ball_launch_velocity()

	return PaddleBounceMath.limit_steepness(
		velocity, GameRules.paddle.paddle_return_angle_max_degrees
	)


func _has_sideways_speed(velocity: Vector2) -> bool:
	return absf(velocity.x) >= MIN_SIDEWAYS_SPEED
