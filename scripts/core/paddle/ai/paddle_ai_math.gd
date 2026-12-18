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


## Whether the paddle can reach [param target_position] in [param seconds] from its current speed.
static func can_reach(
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

	var direction: float = signf(difference)
	var toward_speed: float = current_velocity * direction
	var travel: float = 0.0

	if toward_speed < 0.0:
		var reverse_seconds: float = -toward_speed / acceleration

		if seconds <= reverse_seconds:
			return false

		var away_distance: float = toward_speed * toward_speed / (2.0 * acceleration)
		var remaining_seconds: float = seconds - reverse_seconds
		var closing_distance: float = _distance_with_acceleration(
			0.0, max_speed, acceleration, remaining_seconds
		)

		travel = closing_distance - away_distance
	else:
		travel = _distance_with_acceleration(toward_speed, max_speed, acceleration, seconds)

	return travel >= absf(difference)


## Nearest y to [param current_y] in [param arrival_y]'s shrunk hit window, or NAN.
static func nearest_hit_target_y(
	current_y: float,
	arrival_y: float,
	offsets: Vector2,
	contact_margin: float,
	settle_distance: float,
	top: float,
	bottom: float,
) -> float:
	var margin: float = contact_margin - settle_distance
	var hit_min: float = arrival_y - offsets.y - margin
	var hit_max: float = arrival_y - offsets.x + margin
	var low: float = maxf(hit_min, top)
	var high: float = hit_max if not is_finite(bottom) else minf(hit_max, bottom)

	if low > high:
		return NAN

	return clampf(current_y, low, high)


## Nearest y to [param current_y] in [param arrival_y]'s grounded hit window, or NAN.
static func grounded_hit_target_y(
	current_y: float,
	arrival_y: float,
	offsets: Vector2,
	contact_margin: float,
	settle_distance: float,
	bottom: float,
) -> float:
	return nearest_hit_target_y(
		current_y, arrival_y, offsets, contact_margin, settle_distance, bottom, bottom
	)


## Clamps [param value] between [param top] and [param bottom].
static func clamp_to_bounds(value: float, top: float, bottom: float) -> float:
	return clampf(value, top, bottom)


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


## Index of the ball to approach, or -1 when no ball is eligible.
static func choose_approach_index(
	arrival_seconds: Array[float],
	reachable: Array[bool],
	held_index: int,
	chases_unreachable: bool,
	switch_lead: float,
) -> int:
	var candidate_indices: Array[int] = []
	var candidate_seconds: Array[float] = []

	for index in arrival_seconds.size():
		var seconds: float = arrival_seconds[index]

		if is_finite(seconds) and not reachable[index] and not chases_unreachable:
			continue

		candidate_indices.append(index)
		candidate_seconds.append(seconds)

	if candidate_indices.is_empty():
		return -1

	var held_candidate: int = candidate_indices.find(held_index)
	var chosen_candidate: int = first_arrival_index(candidate_seconds, held_candidate, switch_lead)

	return candidate_indices[chosen_candidate]


static func _distance_with_acceleration(
	initial_speed: float, max_speed: float, acceleration: float, seconds: float
) -> float:
	var speed: float = clampf(initial_speed, 0.0, max_speed)
	var time_to_max: float = (max_speed - speed) / acceleration

	if seconds <= time_to_max:
		return speed * seconds + 0.5 * acceleration * seconds * seconds

	var distance_to_max: float = (speed + max_speed) * 0.5 * time_to_max

	return distance_to_max + max_speed * (seconds - time_to_max)
