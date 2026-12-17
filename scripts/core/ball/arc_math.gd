class_name ArcMath
extends RefCounted

## Least downward bend (px/s^2, +y down) an arc gets, all of it for arcs that peak under the cap.
const ARC_BEND: float = 600.0

## Floor on the climb's cosine, so a near-vertical climb gets a large but finite bend.
const MIN_COSINE: float = 0.0001

## Floor on the height left to the cap, so a ball already at the cap gets a large but finite bend.
const MIN_HEIGHT_LEFT: float = 1.0


## Downward acceleration that levels a constant-speed climb off within arc_height_max of the bound.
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


## The velocity after one arc frame: bent down to stay under the cap, then held at speed.
static func arc_step(
	velocity: Vector2, speed: float, arc_height_max: float, height_climbed: float, delta: float
) -> Vector2:
	# Solved from where this frame's step leaves the ball, so the discrete climb stays under the cap.
	var climb_this_frame: float = -velocity.y * delta
	var bend: float = arc_acceleration(velocity, arc_height_max, height_climbed + climb_this_frame)
	var bent: Vector2 = velocity + Vector2(0.0, bend * delta)

	# A dead-vertical climb keeps its heading under the bend, so it slows instead of holding speed.
	if is_zero_approx(bent.x):
		return bent

	return bent.normalized() * speed
