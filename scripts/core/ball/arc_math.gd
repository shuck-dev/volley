## The maths that bends a ball's flight into an arc.

class_name ArcMath
extends RefCounted

## Least downward bend (px/s^2, +y down) an arc gets, all of it for arcs that peak under the cap.
const ARC_BEND: float = 600.0

## Floor on the climb's cosine, so a near-vertical climb gets a large but finite bend.
const MIN_COSINE: float = 0.0001

## Floor on the height left to the cap, so a ball already at the cap gets a large but finite bend.
const MIN_HEIGHT_LEFT: float = 1.0


## Downward acceleration that levels a constant-speed climb off within [param arc_height_max].
static func arc_acceleration(
	velocity: Vector2, arc_height_max: float, height_climbed: float = 0.0
) -> float:
	if arc_height_max <= 0.0:
		return 0.0

	if velocity.y >= 0.0:
		return ARC_BEND

	var speed: float = velocity.length()
	var cosine: float = maxf(absf(velocity.x) / speed, MIN_COSINE)

	# Held at constant speed, the climb turns at bend * cos / speed, so it levels off after this.
	var turn_height: float = speed * speed * log(1.0 / cosine)
	var height_left: float = maxf(arc_height_max - height_climbed, MIN_HEIGHT_LEFT)

	return maxf(ARC_BEND, turn_height / height_left)


## Returns the velocity after one arc frame, bent under the height cap at constant speed.
static func arc_step(
	velocity: Vector2, speed: float, arc_height_max: float, height_climbed: float, delta: float
) -> Vector2:
	# Reading one step ahead stops a single frame climbing past the cap.
	var height_after_step: float = height_climbed - velocity.y * delta
	var bend: float = arc_acceleration(velocity, arc_height_max, height_after_step)
	var bent: Vector2 = velocity + Vector2(0.0, bend * delta)

	# Holding speed cannot turn a dead-vertical climb, so it slows under the bend instead.
	if is_zero_approx(bent.x):
		return bent

	return bent.normalized() * speed
