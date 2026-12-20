## Pure geometry and motion for whether a paddle can meet a predicted arrival.

class_name PaddleAIReach
extends RefCounted

## How far past a travel bound a paddle may rest and still count as in place, in pixels.
const BOUND_OVERSHOOT := 1.0

## Predicted ball y where it crosses the paddle's lane, in world pixels.
var arrival_y: float

## Lowest and highest racket y offsets from the paddle centre while airborne, in pixels.
var airborne_offsets: Vector2

## Lowest and highest racket y offsets from the paddle centre while grounded, in pixels.
var grounded_offsets: Vector2

## Hit window margin inside the racket's reach after its settling distance, in pixels.
var hit_margin: float

## Topmost y the paddle's centre can reach, in world pixels.
var top: float

## Bottommost y the paddle's centre can reach, in world pixels.
var bottom: float


func _init(
	reach_arrival_y: float,
	reach_airborne_offsets: Vector2,
	reach_grounded_offsets: Vector2,
	contact_margin: float,
	settle_distance: float,
	reach_top: float,
	reach_bottom: float,
) -> void:
	arrival_y = reach_arrival_y
	airborne_offsets = reach_airborne_offsets
	grounded_offsets = reach_grounded_offsets
	hit_margin = contact_margin - settle_distance
	top = reach_top
	bottom = reach_bottom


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
	var hit_min: float = arrival_y - offsets.y - hit_margin
	var hit_max: float = arrival_y - offsets.x + hit_margin
	var low: float = maxf(hit_min, window_top)
	var high: float = minf(hit_max, window_bottom)

	if low > high:
		return NAN

	# A paddle already inside the hit window stays put, even a hair past the travel bound.
	var within_bounds: bool = (
		current_y >= window_top and current_y <= window_bottom + BOUND_OVERSHOOT
	)

	if within_bounds and current_y >= hit_min and current_y <= hit_max:
		return current_y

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
