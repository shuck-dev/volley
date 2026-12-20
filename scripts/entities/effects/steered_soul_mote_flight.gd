## A burst mote stepped toward the catcher on the CPU so Sam moving turns it, not shifts it.

class_name SteeredSoulMoteFlight
extends SoulMoteInstance


## Tunables one steered step reads, matching the field's burst exports.
class Tuning:
	## Seconds a mote drifts out before it turns for the catcher.
	var attract_delay: float

	## Speed in pixels per second a mote closes on the catcher once it turns.
	var attract_speed: float

	## How far in pixels a mote drifts out on its opening heading.
	var drift_distance: float

	## Degrees per second a homing mote turns toward the catcher.
	var turn_rate_degrees_per_second: float

	## Seconds of flight the trail reaches back over.
	var trail_seconds: float

	## Distance in pixels from the catcher a mote lands within.
	var landing_distance: float

	func _init(
		burst_delay: float,
		burst_speed: float,
		burst_distance: float,
		burst_turn_rate_degrees_per_second: float,
		burst_trail_seconds: float,
		burst_landing_distance: float
	) -> void:
		attract_delay = burst_delay
		attract_speed = burst_speed
		drift_distance = burst_distance
		turn_rate_degrees_per_second = burst_turn_rate_degrees_per_second
		trail_seconds = burst_trail_seconds
		landing_distance = burst_landing_distance

	## Speed in pixels per second the opening drift starts at.
	func drift_start_speed() -> float:
		return 2.0 * drift_distance / attract_delay


## World position in pixels on the field canvas.
var position := Vector2.ZERO

## Unit direction in world space the mote travels.
var heading := Vector2.RIGHT

## Speed in pixels per second along [member heading].
var speed := 0.0

## Seconds since release on the field clock.
var age := 0.0

## World point the trail tail currently sits at, trailing the mote by its trail time.
var trail_tail := Vector2.ZERO

## World points the trail passed through, oldest first.
var trail_positions: Array[Vector2] = []

## Field clock seconds each point in [member trail_positions] was reached, matching order.
var trail_times: Array[float] = []


func _init(
	flight_instance: int,
	carried_soul: int,
	start: Vector2,
	heading_direction: Vector2,
	start_speed: float,
	flight_spawn_time: float
) -> void:
	super(flight_instance, carried_soul, flight_spawn_time)
	position = start
	heading = heading_direction
	speed = start_speed
	trail_tail = start
	trail_positions.append(start)
	trail_times.append(flight_spawn_time)


## Infinities keep this flight counted until its instance clears on landing.
func arrival_time() -> float:
	return INF


## World position the mote is drawn at on the field clock [param clock].
func position_at(_clock: float) -> Vector2:
	return position


## World position where a retired flight is taken from, its last drawn point.
func end_position() -> Vector2:
	return position


## The transform the shaders unpack as position, trail tail and heading.
func packed_transform() -> Transform2D:
	return Transform2D(position, trail_tail, heading)


## The custom data the shaders unpack as a steered flight.
func packed_custom_data() -> Color:
	return Color(0.0, 0.0, 1.0, 0.0)


## Advances this mote by [param delta] seconds toward [param target] at [param clock].
func advance(delta: float, target: Vector2, clock: float, tuning: Tuning) -> void:
	age += delta

	if age < tuning.attract_delay:
		var drift_fraction := age / tuning.attract_delay
		speed = tuning.drift_start_speed() * (1.0 - drift_fraction)
	else:
		turn_toward(target, delta, tuning.turn_rate_degrees_per_second)
		speed = move_toward(speed, tuning.attract_speed, tuning.attract_speed * delta)

	position += heading * speed * delta
	record_trail(clock, tuning.trail_seconds)


## Whether homing reached within [member Tuning.landing_distance] of [param target].
func has_landed(target: Vector2, tuning: Tuning) -> bool:
	return age >= tuning.attract_delay and position.distance_to(target) <= tuning.landing_distance


## Turns heading toward [param target] within [param turn_rate_degrees_per_second] degrees a second.
func turn_toward(target: Vector2, delta: float, turn_rate_degrees_per_second: float) -> void:
	var to_target := target - position
	var distance := to_target.length()

	if distance <= 0.0:
		return

	var target_direction := to_target / distance
	var turn_rate := turn_rate_degrees_per_second
	var turning_radius := speed / deg_to_rad(turn_rate_degrees_per_second)

	# Turns faster near the catcher so a close mote does not orbit it.
	if distance < turning_radius:
		turn_rate *= turning_radius / maxf(distance, 1.0)

	var maximum_turn := deg_to_rad(turn_rate) * delta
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
