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
