## Pure geometry and motion for whether a paddle can meet a predicted arrival.

class_name PaddleAIReach
extends RefCounted

var arrival_y: float
var airborne_offsets: Vector2
var grounded_offsets: Vector2
var contact_margin: float
var settle_distance: float
var top: float
var bottom: float


func _init(
	arrival_y_value: float,
	airborne: Vector2,
	grounded: Vector2,
	margin: float,
	settle: float,
	top_bound: float,
	bottom_bound: float,
) -> void:
	arrival_y = arrival_y_value
	airborne_offsets = airborne
	grounded_offsets = grounded
	contact_margin = margin
	settle_distance = settle
	top = top_bound
	bottom = bottom_bound


## Whether the paddle can meet the arrival within [param seconds] from its current speed.
func can_meet(
	current_y: float,
	current_velocity: float,
	seconds: float,
	max_speed: float,
	acceleration: float,
) -> bool:
	var airborne_target: float = target_y(current_y)

	if (
		not is_nan(airborne_target)
		and can_move_to(
			current_y, current_velocity, airborne_target, seconds, max_speed, acceleration
		)
	):
		return true

	if not is_finite(bottom):
		return false

	var grounded_target: float = target_y(current_y, true)

	return (
		not is_nan(grounded_target)
		and can_move_to(
			current_y, current_velocity, grounded_target, seconds, max_speed, acceleration
		)
	)


## Nearest paddle y inside the hit window to [param current_y], or NAN when none exists.
func target_y(current_y: float, grounded: bool = false) -> float:
	var offsets: Vector2 = grounded_offsets if grounded else airborne_offsets
	var window_top: float = bottom if grounded else top

	return _window_target_y(current_y, window_top, bottom, offsets)


## Whether the paddle can move to [param target_position] within [param seconds] from its speed.
static func can_move_to(
	current_position: float,
	current_velocity: float,
	target_position: float,
	seconds: float,
	max_speed: float,
	acceleration: float,
) -> bool:
	var difference: float = target_position - current_position

	if is_zero_approx(difference):
		return true

	if seconds <= 0.0 or max_speed <= 0.0 or acceleration <= 0.0:
		return false

	return (
		_travel_toward(current_velocity, difference, seconds, max_speed, acceleration)
		>= absf(difference)
	)


func _window_target_y(
	current_y: float, window_top: float, window_bottom: float, offsets: Vector2
) -> float:
	var margin: float = contact_margin - settle_distance
	var hit_min: float = arrival_y - offsets.y - margin
	var hit_max: float = arrival_y - offsets.x + margin
	var low: float = maxf(hit_min, window_top)
	var high: float = hit_max if not is_finite(window_bottom) else minf(hit_max, window_bottom)

	if low > high:
		return NAN

	return clampf(current_y, low, high)


static func _travel_toward(
	current_velocity: float,
	difference: float,
	seconds: float,
	max_speed: float,
	acceleration: float,
) -> float:
	var direction: float = signf(difference)
	var toward_speed: float = current_velocity * direction

	if toward_speed >= 0.0:
		return _distance_with_acceleration(toward_speed, max_speed, acceleration, seconds)

	var reverse_seconds: float = -toward_speed / acceleration

	if seconds <= reverse_seconds:
		return 0.0

	var away_distance: float = toward_speed * toward_speed / (2.0 * acceleration)
	var remaining_seconds: float = seconds - reverse_seconds
	var closing_distance: float = _distance_with_acceleration(
		0.0, max_speed, acceleration, remaining_seconds
	)

	return closing_distance - away_distance


static func _distance_with_acceleration(
	initial_speed: float, max_speed: float, acceleration: float, seconds: float
) -> float:
	var speed: float = clampf(initial_speed, 0.0, max_speed)
	var time_to_max: float = (max_speed - speed) / acceleration

	if seconds <= time_to_max:
		return speed * seconds + 0.5 * acceleration * seconds * seconds

	var distance_to_max: float = (speed + max_speed) * 0.5 * time_to_max

	return distance_to_max + max_speed * (seconds - time_to_max)
