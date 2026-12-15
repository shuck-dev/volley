class_name PaddleAIMath
extends RefCounted


## Predicts the ball's intercept y at target_x under PLAY-ARC physics, within the paddle's travel.
static func predict_intercept(
	ball_position: Vector2,
	ball_velocity: Vector2,
	target_x: float,
	bound_y: float,
	gravity: float,
	paddle_travel_bound: float,
) -> float:
	var horizontal_speed: float = absf(ball_velocity.x)

	if horizontal_speed < 1.0:
		return ball_position.y

	var time_to_reach: float = absf(target_x - ball_position.x) / horizontal_speed
	var intercept_y: float = _simulate_intercept_y(
		ball_position.y, ball_velocity.y, bound_y, gravity, time_to_reach
	)

	return clampf(intercept_y, -paddle_travel_bound, paddle_travel_bound)


static func _simulate_intercept_y(
	start_y: float,
	start_vertical_velocity: float,
	bound_y: float,
	gravity: float,
	time_to_reach: float,
) -> float:
	var step_count: int = 32
	var step_seconds: float = time_to_reach / float(step_count)
	var current_y: float = start_y
	var vertical_velocity: float = start_vertical_velocity

	for _step in range(step_count):
		if current_y < bound_y:
			vertical_velocity += gravity * step_seconds

		current_y += vertical_velocity * step_seconds

	return current_y


## Speed that closes on the target and brakes to rest settle_distance short of it.
static func approach_velocity(
	current_velocity: float,
	difference: float,
	max_speed: float,
	acceleration: float,
	settle_distance: float,
	delta: float,
) -> float:
	var braking_room: float = maxf(absf(difference) - settle_distance, 0.0)
	var target_speed: float = minf(max_speed, sqrt(2.0 * acceleration * braking_room))

	return move_toward(current_velocity, signf(difference) * target_speed, acceleration * delta)


## Returns a random offset in pixels from a normal distribution, clamped to twice noise_range.
## Returns 0 if noise_range is zero.
static func random_offset(noise_range: float) -> float:
	if noise_range <= 0.0:
		return 0.0

	return clampf(randfn(0.0, noise_range), -noise_range * 2.0, noise_range * 2.0)
