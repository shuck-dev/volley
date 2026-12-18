## Pure maths for which ball the paddle AI plays, how it closes on it and how far off its aim lands.

class_name PaddleAIMath
extends RefCounted


## Speed that closes on the target and brakes to rest [param settle_distance] short of it.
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


## Returns a normally distributed offset in pixels, clamped to twice [param noise_range].
static func random_offset(noise_range: float) -> float:
	if noise_range <= 0.0:
		return 0.0

	return clampf(randfn(0.0, noise_range), -noise_range * 2.0, noise_range * 2.0)


## Whether the paddle can close on [param target_position] within [param seconds].
static func can_reach(
	current_position: float,
	current_velocity: float,
	target_position: float,
	seconds: float,
	max_speed: float,
	acceleration: float,
	tolerance: float = 0.0,
) -> bool:
	var difference: float = target_position - current_position

	if absf(difference) <= tolerance:
		return true

	if seconds <= 0.0 or max_speed <= 0.0 or acceleration <= 0.0:
		return false

	var direction: float = signf(difference)
	var toward_speed: float = current_velocity * direction
	var travel: float = 0.0

	if toward_speed < 0.0:
		var reverse_seconds: float = -toward_speed / acceleration

		if seconds <= reverse_seconds:
			return false

		var away_distance: float = toward_speed * toward_speed / (2.0 * acceleration)
		var remaining_seconds: float = seconds - reverse_seconds

		travel = (
			-away_distance
			+ _distance_with_acceleration(0.0, max_speed, acceleration, remaining_seconds)
		)
	else:
		travel = _distance_with_acceleration(toward_speed, max_speed, acceleration, seconds)

	return travel >= absf(difference) - tolerance


## The soonest arrival's index, or [param held_index] unless beaten by [param switch_lead] seconds.
static func first_arrival_index(
	arrival_seconds: Array[float], held_index: int, switch_lead: float
) -> int:
	var first_index: int = arrival_seconds.find(arrival_seconds.min())

	if (
		held_index >= 0
		and arrival_seconds[held_index] <= arrival_seconds[first_index] + switch_lead
	):
		return held_index

	return first_index


static func _distance_with_acceleration(
	initial_speed: float, max_speed: float, acceleration: float, seconds: float
) -> float:
	var speed: float = clampf(initial_speed, 0.0, max_speed)
	var time_to_max: float = (max_speed - speed) / acceleration

	if seconds <= time_to_max:
		return speed * seconds + 0.5 * acceleration * seconds * seconds

	return (
		speed * time_to_max
		+ 0.5 * acceleration * time_to_max * time_to_max
		+ max_speed * (seconds - time_to_max)
	)
