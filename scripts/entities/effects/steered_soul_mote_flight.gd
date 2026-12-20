## A burst mote stepped toward the catcher on the CPU so Sam moving turns it, not shifts it.

class_name SteeredSoulMoteFlight
extends SoulMoteFlight

var position := Vector2.ZERO
var heading := Vector2.RIGHT
var speed := 0.0
var age := 0.0
var trail_tail := Vector2.ZERO
var trail_positions: Array[Vector2] = []
var trail_times: Array[float] = []


func _init(
	flight_slot: int,
	carried_soul: int,
	start: Vector2,
	heading_direction: Vector2,
	start_speed: float,
	flight_spawn_time: float
) -> void:
	super(flight_slot, carried_soul, SoulMoteCurve.new(start, start, start), flight_spawn_time, 1.0)
	position = start
	heading = heading_direction
	speed = start_speed
	trail_tail = start
	trail_positions.append(start)
	trail_times.append(flight_spawn_time)


## Infinities keep this flight counted until its slot retires on landing.
func arrival_time() -> float:
	return INF


## The transform the shaders unpack as position, trail tail and heading.
func packed_transform() -> Transform2D:
	return Transform2D(position, trail_tail, heading)


## The custom data the shaders unpack as a steered flight.
func packed_custom_data() -> Color:
	return Color(0.0, 0.0, 1.0, 0.0)


## Turns this mote's heading toward [param target] within its turn rate.
func turn_toward(target: Vector2, delta: float, turn_degrees_per_second: float) -> void:
	var to_target := target - position
	var distance := to_target.length()

	if distance <= 0.0:
		return

	var target_direction := to_target / distance
	var turn_degrees := turn_degrees_per_second
	var turning_radius := speed / deg_to_rad(turn_degrees_per_second)

	# Turns faster near the catcher so a close mote does not orbit it.
	if distance < turning_radius:
		turn_degrees *= turning_radius / maxf(distance, 1.0)

	var maximum_turn := deg_to_rad(turn_degrees) * delta
	var turn := clampf(heading.angle_to(target_direction), -maximum_turn, maximum_turn)

	heading = heading.rotated(turn)


## Records the path at [param clock] and keeps the trail tail [param trail_seconds] back.
func record_trail(clock: float, trail_seconds: float) -> void:
	trail_positions.append(position)
	trail_times.append(clock)

	var tail_time := maxf(clock - trail_seconds, spawn_time)

	while trail_times.size() > 1 and trail_times[1] <= tail_time:
		trail_positions.pop_front()
		trail_times.pop_front()

	if trail_times.size() == 1:
		trail_tail = trail_positions[0]

		return

	var first_time := trail_times[0]
	var second_time := trail_times[1]
	var gap := maxf(second_time - first_time, 0.0001)
	var blend := clampf((tail_time - first_time) / gap, 0.0, 1.0)

	trail_tail = trail_positions[0].lerp(trail_positions[1], blend)
