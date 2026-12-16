class_name PaddleBounceMath
extends RefCounted

const BOUNCE_MAX_ANGLE_DEGREES := 87.0


## Returns the direction a bounce sends the ball in, or null if it has no horizontal motion.
static func bounce_direction(
	ball_velocity: Vector2,
	ball_position: Vector2,
	paddle_position: Vector2,
	paddle_half_height: float,
	return_angle_max_degrees: float,
	return_angle_floor_degrees: float,
) -> Variant:
	var horizontal_sign: float = reverse_incoming_direction(ball_velocity)

	if horizontal_sign == 0.0:
		return null

	return return_direction(
		horizontal_sign,
		signf(ball_velocity.y),
		ball_position,
		paddle_position,
		paddle_half_height,
		return_angle_max_degrees,
		return_angle_floor_degrees,
	)


## Returns a hit's direction along `horizontal_sign`, angled by where the ball met the paddle.
## A zero `incoming_y_sign` (a resting ball) breaks a dead-centre contact downward.
static func return_direction(
	horizontal_sign: float,
	incoming_y_sign: float,
	ball_position: Vector2,
	paddle_position: Vector2,
	paddle_half_height: float,
	return_angle_max_degrees: float,
	return_angle_floor_degrees: float,
) -> Vector2:
	var placement_angle: float = (
		contact_placement(
			ball_position, paddle_position, paddle_half_height, return_angle_max_degrees
		)
		* deg_to_rad(return_angle_max_degrees)
	)
	var target_angle: float = clamp_to_legal_bounce_range(
		placement_angle,
		incoming_y_sign,
		return_angle_floor_degrees,
		BOUNCE_MAX_ANGLE_DEGREES,
	)

	return launch_direction(target_angle, horizontal_sign)


## Returns the horizontal direction a swing from lane `paddle_x` drives a ball: toward the court.
static func court_facing_sign(paddle_x: float) -> float:
	return -signf(paddle_x)


## Returns a free ball's velocity after a swing along `direction`, capped at `max_speed`.
## Motion back toward the paddle is cancelled first, so a struck ball always leaves the paddle.
static func free_launch_velocity(
	ball_velocity: Vector2, direction: Vector2, swing_speed: float, max_speed: float
) -> Vector2:
	var kept_velocity: Vector2 = ball_velocity

	if signf(kept_velocity.x) == -signf(direction.x):
		kept_velocity.x = 0.0

	return (kept_velocity + direction * swing_speed).limit_length(max_speed)


## Returns the horizontal direction a bounce sends the ball in, opposite its incoming direction.
static func reverse_incoming_direction(ball_velocity: Vector2) -> float:
	return -signf(ball_velocity.x)


## Returns where the ball made contact on the paddle face, -1 (top) to 1 (bottom).
static func contact_placement(
	ball_position: Vector2,
	paddle_position: Vector2,
	paddle_half_height: float,
	return_angle_max_degrees: float,
) -> float:
	if return_angle_max_degrees <= 0.0 or paddle_half_height <= 0.0:
		return 0.0

	return clampf((ball_position.y - paddle_position.y) / paddle_half_height, -1.0, 1.0)


## Returns the angle clamped off dead-horizontal and dead-vertical.
## A zero-magnitude tie breaks toward the ball's incoming vertical direction.
static func clamp_to_legal_bounce_range(
	angle: float, incoming_y_sign: float, min_degrees: float, max_degrees: float
) -> float:
	var floor_angle: float = deg_to_rad(min_degrees)
	var ceiling_angle: float = deg_to_rad(max_degrees)
	var direction_sign: float = signf(angle)

	if direction_sign == 0.0:
		direction_sign = incoming_y_sign

	if direction_sign == 0.0:
		direction_sign = 1.0

	var magnitude: float = clampf(absf(angle), floor_angle, ceiling_angle)

	return direction_sign * magnitude


## Returns the unit direction vector for a bounce at the given angle and horizontal sign.
## `velocity` turned no steeper than `max_degrees` off horizontal, keeping its speed and signs.
static func limit_steepness(velocity: Vector2, max_degrees: float) -> Vector2:
	var steepest: float = deg_to_rad(max_degrees)

	if atan2(absf(velocity.y), absf(velocity.x)) <= steepest:
		return velocity

	var heading := Vector2(signf(velocity.x) * cos(steepest), signf(velocity.y) * sin(steepest))

	return heading * velocity.length()


static func launch_direction(target_angle: float, horizontal_sign: float) -> Vector2:
	return Vector2(horizontal_sign * cos(target_angle), sin(target_angle))
