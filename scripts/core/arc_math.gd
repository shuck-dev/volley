class_name ArcMath
extends RefCounted

## Downward arc bend in px/s^2 (+y down) for arcs that peak below the cap.
const ARC_BEND: float = 600.0


## Downward acceleration that keeps a constant-speed arc's apex within arc_height_max of the bound.
## A no-upward entry still gets the full bend so it heads down.
static func arc_acceleration(
	velocity: Vector2, arc_height_max: float, height_climbed: float = 0.0
) -> float:
	if arc_height_max <= 0.0:
		return 0.0

	if velocity.y >= 0.0:
		return ARC_BEND

	var speed: float = velocity.length()
	var cosine: float = maxf(absf(velocity.x) / speed, 0.0001)

	# Held at constant speed, a climb levels off after speed^2 * ln(1 / cos) / bend.
	var turn_height: float = speed * speed * log(1.0 / cosine)
	var height_left: float = maxf(arc_height_max - height_climbed, 1.0)

	return maxf(ARC_BEND, turn_height / height_left)


## The velocity after one arc frame: bent downward, then held at speed.
static func arc_step(velocity: Vector2, acceleration: float, speed: float, delta: float) -> Vector2:
	var bent: Vector2 = velocity + Vector2(0.0, acceleration * delta)

	# Holding speed cannot turn a dead-vertical climb, so it slows under the bend instead.
	if is_zero_approx(bent.x):
		return bent

	return bent.normalized() * speed
