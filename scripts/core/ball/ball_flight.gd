## Predicts where and when a ball in play reaches a vertical line, through its arcs and bounces.

class_name BallFlight
extends RefCounted


## Where and when a ball's flight crosses the line it was predicted against.
class Arrival:
	var position_y := 0.0
	var seconds := 0.0

	func _init(arrival_y: float, arrival_seconds: float) -> void:
		position_y = arrival_y
		seconds = arrival_seconds


## Steps the ball's flight as Ball moves it, or returns null if it heads away or is too late.
static func predict_arrival(
	ball: Ball, target_x: float, step_seconds: float, max_seconds: float
) -> Arrival:
	return predict_path_arrival(
		ball.global_position,
		ball.linear_velocity,
		ball.pace.scaled_speed,
		ball.bound_y,
		ball.arc_height_max,
		ball.floor_y - ball.get_radius(),
		target_x,
		step_seconds,
		max_seconds,
	)


## Returns the first crossing of target_x, with lowest_y the deepest the ball's centre goes.
static func predict_path_arrival(
	position: Vector2,
	velocity: Vector2,
	speed: float,
	bound_y: float,
	arc_height_max: float,
	lowest_y: float,
	target_x: float,
	step_seconds: float,
	max_seconds: float,
) -> Arrival:
	var heading_x: float = signf(target_x - position.x)

	if speed <= 0.0 or heading_x * velocity.x <= 0.0:
		return null

	var elapsed := 0.0

	while elapsed < max_seconds:
		if position.y < bound_y:
			var arc_velocity: Vector2 = ArcMath.arc_step(
				velocity, speed, arc_height_max, bound_y - position.y, step_seconds
			)
			var next_position: Vector2 = position + arc_velocity * step_seconds

			if heading_x * (target_x - next_position.x) <= 0.0:
				var fraction: float = (target_x - position.x) / (next_position.x - position.x)

				return _arrival_within(
					lerpf(position.y, next_position.y, fraction),
					elapsed + step_seconds * fraction,
					max_seconds,
				)

			position = next_position
			velocity = arc_velocity
			elapsed += step_seconds

			continue

		velocity = velocity.normalized() * speed

		if heading_x * velocity.x <= 0.0:
			return null

		# Below the bound the ball flies straight, so each leg is solved in one step.
		var seconds_to_target: float = (target_x - position.x) / velocity.x
		var seconds_to_turn: float = INF

		if velocity.y > 0.0:
			seconds_to_turn = maxf((lowest_y - position.y) / velocity.y, 0.0)
		elif velocity.y < 0.0:
			seconds_to_turn = maxf((bound_y - position.y) / velocity.y, 0.0)

		if seconds_to_target <= seconds_to_turn:
			return _arrival_within(
				position.y + velocity.y * seconds_to_target,
				elapsed + seconds_to_target,
				max_seconds
			)

		position += velocity * seconds_to_turn
		elapsed += seconds_to_turn

		if velocity.y > 0.0:
			velocity.y = -velocity.y
		else:
			# Nudged over the bound so the next pass bends it, as Ball starts its arc there.
			position.y = bound_y - 0.01

	return null


static func _arrival_within(position_y: float, seconds: float, max_seconds: float) -> Arrival:
	if seconds > max_seconds:
		return null

	return Arrival.new(position_y, seconds)
