## The maths for where a hit sends the ball.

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


## A hit's direction along [param horizontal_sign], angled by contact, down at rest dead centre.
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


## Returns the horizontal direction toward the court for a swing from lane [param paddle_x].
static func court_facing_sign(paddle_x: float) -> float:
	return -signf(paddle_x)


## A free ball's swung velocity, cancelling motion toward the paddle, capped at [param max_speed].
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


## Returns the angle clamped off flat and vertical, a zero angle taking the incoming y, else down.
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


## [param velocity] turned no steeper than [param max_degrees] off flat, keeping speed and signs.
static func limit_steepness(velocity: Vector2, max_degrees: float) -> Vector2:
	var steepest: float = deg_to_rad(max_degrees)

	if atan2(absf(velocity.y), absf(velocity.x)) <= steepest:
		return velocity

	var heading := Vector2(signf(velocity.x) * cos(steepest), signf(velocity.y) * sin(steepest))

	return heading * velocity.length()


## Returns the unit direction vector for a bounce at the given angle and horizontal sign.
static func launch_direction(target_angle: float, horizontal_sign: float) -> Vector2:
	return Vector2(horizontal_sign * cos(target_angle), sin(target_angle))
