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


## A ball's flight stepped the way Ball moves, built fresh per arrival as stepping moves it on.
class Path:
	var _position: Vector2
	var _velocity: Vector2
	var _speed: float
	var _bounds: CourtBounds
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
		_lowest_y = bounds.floor_y - radius

	## Returns where and when the flight first crosses target_x, or null if it turns away or is late.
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
	var path := (
		Path
		. new(
			ball.global_position,
			ball.linear_velocity,
			ball.pace.scaled_speed,
			ball.court_bounds,
			ball.get_radius(),
		)
	)

	return path.arrival_at(target_x, step_seconds, max_seconds)
