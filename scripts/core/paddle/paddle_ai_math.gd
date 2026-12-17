## Pure maths for how the paddle AI closes on its target and how far off its aim lands.

class_name PaddleAIMath
extends RefCounted


## Speed that closes on the target and brakes to rest settle_distance short of it.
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


## Returns a random offset in pixels from a normal distribution, clamped to twice noise_range.
## Returns 0 if noise_range is zero.
static func random_offset(noise_range: float) -> float:
	if noise_range <= 0.0:
		return 0.0

	return clampf(randfn(0.0, noise_range), -noise_range * 2.0, noise_range * 2.0)
