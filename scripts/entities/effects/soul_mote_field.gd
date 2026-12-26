## Flies launched motes on GPU curves and steps burst motes home on the CPU each frame.
## The shaders draw in their canvas space, so the field and its drawers stay at the origin.

class_name SoulMoteField
extends Node2D

## Emitted once per frame with the soul of every released burst mote whose flight ended in it.
signal souls_landed(soul: int)

## Emitted once per frame when any released burst mote landed in it.
signal motes_landed

## A spawn time this far back keeps an unused instance hidden.
const UNUSED_SPAWN_TIME := -1000.0

## Draws every mote's body.
@export var bodies: MultiMeshInstance2D

## Draws every mote's additive halo, sharing the bodies' instances.
@export var glows: MultiMeshInstance2D

## Draws every mote's additive trail.
@export var trails: MultiMeshInstance2D

## Most motes drawn at once, past which the oldest stops drawing while its soul still lands.
@export_range(1, 8192) var capacity := 2048

@export_group("Burst")
## Seconds a burst mote spends drifting out before it turns for the catcher.
@export_range(0.1, 10.0) var attract_delay := 2.0

## Speed in pixels per second a burst mote closes on the catcher once it turns.
@export var attract_speed := 500.0

## How far in pixels a burst mote drifts out on its opening heading.
@export var drift_distance := 200.0

## Degrees per second a homing burst mote turns toward the catcher.
@export_range(1.0, 1440.0) var turn_degrees_per_second := 240.0

## Distance in pixels from the catcher a burst mote lands within.
@export_range(1.0, 100.0) var landing_distance := 18.0

@export_group("Launch")
## How far a launched mote's curve bows out along its launch direction, as a share of its trip.
@export_range(0.0, 2.0) var launch_bow := 0.5

@export_group("Trail")
## How many points each trail strip holds, tail to head.
@export_range(2, 64) var trail_points := 12

## Seconds of flight the trail reaches back over.
@export_range(0.01, 1.0) var trail_seconds := 0.1

## The catcher burst motes fly to, set by the court once the paddle spawns.
var catcher: SoulCatcher

var _clock := 0.0
var _last_arrival := 0.0
var _next_instance := 0
var _instances_used := 0
var _landings := SoulLandingSchedule.new()
var _flights: Array[SoulMoteInstance] = []
var _steered: Array[SteeredSoulMoteFlight] = []
var _steered_tuning: SteeredSoulMoteFlight.Tuning
var _catcher_previous := Vector2.ZERO
var _catcher_current := Vector2.ZERO
var _materials: Array[ShaderMaterial] = []


func _ready() -> void:
	for drawer in _drawers():
		# Flight data is written every process frame, so the drawers must not interpolate it.
		drawer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_materials.append(drawer.material as ShaderMaterial)

	var unused := _unused_flight()
	var instances := SoulMoteMeshes.build_quad_multimesh(capacity, unused)

	bodies.multimesh = instances
	glows.multimesh = instances
	trails.multimesh = SoulMoteMeshes.build_strip_multimesh(capacity, trail_points, unused)

	_flights.resize(capacity)

	var trail_material := trails.material as ShaderMaterial

	trail_material.set_shader_parameter(&"trail_seconds", trail_seconds)

	_steered_tuning = SteeredSoulMoteFlight.Tuning.new(
		attract_delay,
		attract_speed,
		drift_distance,
		turn_degrees_per_second,
		trail_seconds,
		landing_distance
	)

	_set_flying(false)


func _physics_process(_delta: float) -> void:
	if _has_catcher():
		_catcher_previous = _catcher_current
		_catcher_current = catcher.global_position


func _process(delta: float) -> void:
	_clock += delta

	_advance_steered(delta)

	for shader_material: ShaderMaterial in _materials:
		shader_material.set_shader_parameter(&"now", _clock)

	var landed_soul := _landings.land_due(_clock)

	if landed_soul > 0:
		souls_landed.emit(landed_soul)
		motes_landed.emit()

	if _landings.is_empty() and _steered.is_empty() and _clock >= _last_arrival:
		_set_flying(false)


## Adds a burst mote at global [param start] that drifts along [param heading], then flies home.
func release(soul_value: int, start: Vector2, heading: Vector2) -> void:
	assert(catcher != null, "SoulMoteField was released into before the court wired its catcher")

	_wake()

	var flight := SteeredSoulMoteFlight.new(
		_next_instance,
		soul_value,
		start,
		heading.normalized(),
		_steered_tuning.drift_start_speed(),
		_clock
	)

	_add_instance(flight)
	_steered.append(flight)


## Flies a mote of [param soul_value] from [param start] to a fixed [param end] at [param speed].
## It sets off [param launch_angle] radians off the straight line and bows out along that heading.
func launch(
	soul_value: int, start: Vector2, end: Vector2, launch_angle: float, speed: float
) -> SoulMoteFlight:
	_wake()

	var launch_direction := (end - start).normalized().rotated(launch_angle)
	var bow_distance := start.distance_to(end) * launch_bow
	var curve := SoulMoteCurve.new(start, start + launch_direction * bow_distance, end)

	var flight := SoulMoteFlight.new(
		_next_instance, soul_value, curve, _clock, curve.length_estimate() / speed
	)

	_add_instance(flight)
	_last_arrival = maxf(_last_arrival, flight.arrival_time())

	return flight


## Turns [param flight] from where it is drawn now and flies it to [param end], as launch does.
func redirect(
	flight: SoulMoteInstance, end: Vector2, launch_angle: float, speed: float
) -> SoulMoteFlight:
	var turning_point := _position_of(flight)

	if _is_drawing(flight):
		_write_instance_data(flight.instance_index, _unused_flight())

	var steered := flight as SteeredSoulMoteFlight

	if steered != null:
		_steered.erase(steered)

	return launch(flight.soul_value, turning_point, end, launch_angle, speed)


## Whether [param flight] reached its end, or lost its instance to a newer mote.
func has_landed(flight: SoulMoteInstance) -> bool:
	return not _is_drawing(flight) or _clock >= flight.arrival_time()


## How many motes are in flight on the field's clock, burst and launched alike.
func mote_count() -> int:
	var in_flight := 0

	for instance_index in _instances_used:
		var flight := _flights[instance_index]

		if flight.spawn_time <= _clock and _clock < flight.arrival_time():
			in_flight += 1

	return in_flight


func _drawers() -> Array[MultiMeshInstance2D]:
	return [bodies, glows, trails]


func _has_catcher() -> bool:
	return is_instance_valid(catcher) and catcher.is_inside_tree()


func _catcher_position() -> Vector2:
	var fraction: float = Engine.get_physics_interpolation_fraction()

	return _catcher_previous.lerp(_catcher_current, fraction)


func _unused_flight() -> SoulMoteInstance:
	var nowhere := SoulMoteCurve.new(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)

	return SoulMoteFlight.new(-1, 0, nowhere, UNUSED_SPAWN_TIME, 1.0)


func _is_drawing(flight: SoulMoteInstance) -> bool:
	return _flights[flight.instance_index] == flight


func _position_of(flight: SoulMoteInstance) -> Vector2:
	# A landed flight's spawn time may belong to a clock that has since restarted.
	if has_landed(flight):
		return flight.end_position()

	return flight.position_at(_clock)


func _advance_steered(delta: float) -> void:
	if _steered.is_empty():
		return

	var target := _catcher_position()

	for index in range(_steered.size() - 1, -1, -1):
		var flight := _steered[index]

		flight.advance(delta, target, _clock, _steered_tuning)

		if flight.has_landed(target, _steered_tuning):
			if _is_drawing(flight):
				_write_instance_data(flight.instance_index, _unused_flight())

			_landings.book(_clock, flight.soul_value)
			_steered.remove_at(index)
		elif _is_drawing(flight):
			_write_instance_transform(flight.instance_index, flight)


func _add_instance(flight: SoulMoteInstance) -> void:
	var colour := SoulMath.colour_for(flight.soul_value)

	_write_instance_data(flight.instance_index, flight)

	for multimesh: MultiMesh in [bodies.multimesh, trails.multimesh]:
		multimesh.set_instance_color(flight.instance_index, colour)

	_next_instance = (_next_instance + 1) % capacity
	_instances_used = mini(_instances_used + 1, capacity)


func _write_instance_data(instance_index: int, flight: SoulMoteInstance) -> void:
	_flights[instance_index] = flight

	_write_instance_transform(instance_index, flight)

	var custom_data := flight.packed_custom_data()

	for multimesh: MultiMesh in [bodies.multimesh, trails.multimesh]:
		multimesh.set_instance_custom_data(instance_index, custom_data)


func _write_instance_transform(instance_index: int, flight: SoulMoteInstance) -> void:
	var instance_transform := flight.packed_transform()

	for multimesh: MultiMesh in [bodies.multimesh, trails.multimesh]:
		multimesh.set_instance_transform_2d(instance_index, instance_transform)


func _wake() -> void:
	if is_processing():
		return

	# Nothing is in flight, so the clock restarts near zero and keeps the shader's time precise.
	_clock = 0.0
	_last_arrival = 0.0

	_retire_used_instances()
	_steered.clear()

	if _has_catcher():
		_catcher_current = catcher.global_position
		_catcher_previous = _catcher_current

	_set_flying(true)


# A landed instance keeps its old spawn time, which a restarted clock would bring back into flight.
func _retire_used_instances() -> void:
	var unused := _unused_flight()

	for instance_index in _instances_used:
		_write_instance_data(instance_index, unused)

	_instances_used = 0
	_next_instance = 0


func _set_flying(is_flying: bool) -> void:
	set_physics_process(is_flying)
	set_process(is_flying)

	for drawer in _drawers():
		drawer.visible = is_flying
