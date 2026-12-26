## Predicts where and when a ball in play reaches a vertical line, through its arcs and bounces.

class_name FlightPrediction
extends RefCounted


## Where and when a ball's predicted flight crosses the target line.
class Arrival:
	var position_y := 0.0
	var seconds := 0.0

	func _init(arrival_y: float, arrival_seconds: float) -> void:
		position_y = arrival_y
		seconds = arrival_seconds


## A predicted flight, stepped as Ball moves and used up by one arrival.
class Path:
	var _position: Vector2
	var _velocity: Vector2
	var _speed: float
	var _bounds: CourtBounds
	var _radius: float
	var _lowest_y: float
	var _heading_x := 0.0
	var _elapsed := 0.0
	var _has_turned_away := false

	func _init(
		position: Vector2, velocity: Vector2, speed: float, bounds: CourtBounds, radius: float
	) -> void:
		_position = position
		_velocity = velocity
		_speed = speed
		_bounds = bounds
		_radius = radius
		_lowest_y = bounds.floor_y - radius

	## Returns where and when the flight first crosses [param target_x], or null if away or late.
	func arrival_at(target_x: float, step_seconds: float, max_seconds: float) -> Arrival:
		_heading_x = signf(target_x - _position.x)
		_has_turned_away = _speed <= 0.0 or _heading_x * _velocity.x <= 0.0

		var arrival: Arrival = null

		while arrival == null and not _has_turned_away and _elapsed < max_seconds:
			if _position.y < _bounds.soul_bound_y:
				arrival = _step_arc(target_x, step_seconds)
			else:
				arrival = _solve_straight_leg(target_x)

		if arrival == null or arrival.seconds > max_seconds:
			return null

		return arrival

	## Returns the height midway between up and down returns, at the sooner time, or null if late.
	func arrival_between_returns(
		turn_x: float,
		angle_degrees: float,
		target_x: float,
		step_seconds: float,
		max_seconds: float
	) -> Arrival:
		var contact: Arrival = arrival_at(turn_x, step_seconds, max_seconds)

		if contact == null:
			return null

		var contact_position := Vector2(turn_x, contact.position_y)
		var seconds_left: float = max_seconds - contact.seconds

		var upward: Arrival = _returned_from(contact_position, -angle_degrees).arrival_at(
			target_x, step_seconds, seconds_left
		)

		var downward: Arrival = _returned_from(contact_position, angle_degrees).arrival_at(
			target_x, step_seconds, seconds_left
		)

		if upward == null or downward == null:
			return null

		return Arrival.new(
			(upward.position_y + downward.position_y) / 2.0,
			contact.seconds + minf(upward.seconds, downward.seconds)
		)

	func _returned_from(contact: Vector2, angle_degrees: float) -> Path:
		var direction: Vector2 = PaddleBounceMath.launch_direction(
			deg_to_rad(angle_degrees), -signf(_velocity.x)
		)

		return Path.new(contact, direction * _speed, _speed, _bounds, _radius)

	func _step_arc(target_x: float, step_seconds: float) -> Arrival:
		var arc_velocity: Vector2 = (
			ArcMath
			. arc_step(
				_velocity,
				_speed,
				_bounds.arc_height_max,
				_bounds.soul_bound_y - _position.y,
				step_seconds,
			)
		)

		var next_position: Vector2 = _position + arc_velocity * step_seconds

		if _heading_x * (target_x - next_position.x) <= 0.0:
			var fraction: float = (target_x - _position.x) / (next_position.x - _position.x)

			return Arrival.new(
				lerpf(_position.y, next_position.y, fraction), _elapsed + step_seconds * fraction
			)

		_position = next_position
		_velocity = arc_velocity
		_elapsed += step_seconds

		return null

	# Below the bound the ball flies straight, so each leg is solved in one step.
	func _solve_straight_leg(target_x: float) -> Arrival:
		_velocity = _velocity.normalized() * _speed

		if _heading_x * _velocity.x <= 0.0:
			_has_turned_away = true

			return null

		var seconds_to_target: float = (target_x - _position.x) / _velocity.x
		var seconds_to_turn: float = _seconds_to_turn()

		if seconds_to_target <= seconds_to_turn:
			return Arrival.new(
				_position.y + _velocity.y * seconds_to_target, _elapsed + seconds_to_target
			)

		_position += _velocity * seconds_to_turn
		_elapsed += seconds_to_turn
		_turn()

		return null

	func _seconds_to_turn() -> float:
		if _velocity.y > 0.0:
			return maxf((_lowest_y - _position.y) / _velocity.y, 0.0)

		if _velocity.y < 0.0:
			return maxf((_bounds.soul_bound_y - _position.y) / _velocity.y, 0.0)

		return INF

	func _turn() -> void:
		if _velocity.y > 0.0:
			_velocity.y = -_velocity.y
		else:
			# Nudged over the bound so the next pass bends it, as Ball starts its arc there.
			_position.y = _bounds.soul_bound_y - 0.01


## Predicts the ball's flight as Ball moves it, or returns null if it heads away or is too late.
static func predict_arrival(
	ball: Ball, target_x: float, step_seconds: float, max_seconds: float
) -> Arrival:
	return _path_of(ball).arrival_at(target_x, step_seconds, max_seconds)


## Predicts the ball back at [param target_x] off the wall, or null if it heads away or is too late.
static func predict_wall_return(
	ball: Ball, target_x: float, step_seconds: float, max_seconds: float
) -> Arrival:
	var turn_x: float = ball.court_bounds.wall_x - ball.get_radius()

	return _path_of(ball).arrival_at(mirrored_x(target_x, turn_x), step_seconds, max_seconds)


## Predicts the ball back off a racket, or null if it cannot reach [param turn_x] and return.
static func predict_racket_return(
	ball: Ball,
	turn_x: float,
	angle_degrees: float,
	target_x: float,
	step_seconds: float,
	max_seconds: float
) -> Arrival:
	return _path_of(ball).arrival_between_returns(
		turn_x, angle_degrees, target_x, step_seconds, max_seconds
	)


## Returns the arrival with the fewest seconds to go, or null when there is none.
static func soonest(arrivals: Array[Arrival]) -> Arrival:
	var first: Arrival = null

	for arrival in arrivals:
		if first == null or arrival.seconds < first.seconds:
			first = arrival

	return first


## The x a flight reaches unturned where a bounce at [param turn_x] brings it to [param target_x].
static func mirrored_x(target_x: float, turn_x: float) -> float:
	return 2.0 * turn_x - target_x


static func _path_of(ball: Ball) -> Path:
	return (
		Path
		. new(
			ball.global_position,
			ball.linear_velocity,
			ball.pace.scaled_speed,
			ball.court_bounds,
			ball.get_radius(),
		)
	)
