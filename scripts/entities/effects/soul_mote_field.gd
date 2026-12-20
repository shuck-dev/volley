## Flies soul motes on curves the GPU draws, so a flying mote costs the CPU nothing.
## The shaders draw in their canvas space, so the field and its drawers stay at the origin.

class_name SoulMoteField
extends Node2D

## Emitted once per frame with the soul of every released burst mote whose flight ended in it.
signal souls_landed(soul: int)

## Emitted once per frame when any released burst mote landed in it.
signal motes_landed

## A spawn time this far back keeps an unused instance hidden.
const UNUSED_SPAWN_TIME := -1000.0

## Half the side of the square the motes are drawn within, far past any court.
const DRAW_REACH := 100000.0

## The corners of the quad each body and halo draws on, centred on the mote.
const QUAD_CORNERS: Array[Vector2] = [
	Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)
]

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
var _next_slot := 0
var _slots_used := 0
var _landings := SoulLandingSchedule.new()
var _flights: Array[SoulMoteFlight] = []
var _steered: Array[SteeredSoulMoteFlight] = []
var _catcher_previous := Vector2.ZERO
var _catcher_current := Vector2.ZERO
var _materials: Array[ShaderMaterial] = []


func _ready() -> void:
	var instances := _build_multimesh(_build_quad())

	bodies.multimesh = instances
	glows.multimesh = instances
	trails.multimesh = _build_multimesh(_build_strip())

	_flights.resize(capacity)

	for drawer in _drawers():
		_materials.append(drawer.material as ShaderMaterial)

	var trail_material := trails.material as ShaderMaterial

	trail_material.set_shader_parameter(&"trail_seconds", trail_seconds)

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
		_next_slot, soul_value, start, heading.normalized(), _drift_start_speed(), _clock
	)

	_add_slot(flight)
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
		_next_slot, soul_value, curve, _clock, curve.length_estimate() / speed
	)

	_add_slot(flight)
	_last_arrival = maxf(_last_arrival, flight.arrival_time())

	return flight


## Turns [param flight] from where it is drawn now and flies it to [param end], as launch does.
func redirect(
	flight: SoulMoteFlight, end: Vector2, launch_angle: float, speed: float
) -> SoulMoteFlight:
	var turning_point := _position_of(flight)

	if _is_drawing(flight):
		_write_slot_data(flight.slot, _unused_flight())

	return launch(flight.soul_value, turning_point, end, launch_angle, speed)


## Whether [param flight] reached its end, or lost its slot to a newer mote.
func has_landed(flight: SoulMoteFlight) -> bool:
	return not _is_drawing(flight) or _clock >= flight.arrival_time()


## How many motes are in flight on the field's clock, burst and launched alike.
func mote_count() -> int:
	var in_flight := 0

	for slot in _slots_used:
		var flight := _flights[slot]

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


func _unused_flight() -> SoulMoteFlight:
	var nowhere := SoulMoteCurve.new(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)

	return SoulMoteFlight.new(-1, 0, nowhere, UNUSED_SPAWN_TIME, 1.0)


func _is_drawing(flight: SoulMoteFlight) -> bool:
	return _flights[flight.slot] == flight


func _position_of(flight: SoulMoteFlight) -> Vector2:
	if flight is SteeredSoulMoteFlight:
		return (flight as SteeredSoulMoteFlight).position

	# A landed flight's spawn time may belong to a clock that has since restarted.
	if has_landed(flight):
		return flight.curve.end

	return flight.curve.point_at(flight.progress_at(_clock))


func _drift_start_speed() -> float:
	return 2.0 * drift_distance / attract_delay


func _advance_steered(delta: float) -> void:
	if _steered.is_empty():
		return

	var target := _catcher_position()

	for index in range(_steered.size() - 1, -1, -1):
		var flight := _steered[index]

		_advance_steered_flight(flight, delta, target)

		if flight.position.distance_to(target) <= landing_distance:
			_write_slot_data(flight.slot, _unused_flight())
			_landings.book(_clock, flight.soul_value)
			_steered.remove_at(index)
		else:
			_write_slot_transform(flight.slot, flight)


func _advance_steered_flight(flight: SteeredSoulMoteFlight, delta: float, target: Vector2) -> void:
	flight.age += delta

	if flight.age < attract_delay:
		var drift_fraction := flight.age / attract_delay
		flight.speed = _drift_start_speed() * (1.0 - drift_fraction)
	else:
		flight.turn_toward(target, delta, turn_degrees_per_second)
		flight.speed = move_toward(flight.speed, attract_speed, attract_speed * delta)

	flight.position += flight.heading * flight.speed * delta
	flight.record_trail(_clock, trail_seconds)


func _add_slot(flight: SoulMoteFlight) -> void:
	var colour := SoulMath.colour_for(flight.soul_value)

	_write_slot_data(flight.slot, flight)

	for multimesh: MultiMesh in [bodies.multimesh, trails.multimesh]:
		multimesh.set_instance_color(flight.slot, colour)

	_next_slot = (_next_slot + 1) % capacity
	_slots_used = mini(_slots_used + 1, capacity)


func _write_slot_data(slot: int, flight: SoulMoteFlight) -> void:
	_flights[slot] = flight

	_write_slot_transform(slot, flight)

	var custom_data := flight.packed_custom_data()

	for multimesh: MultiMesh in [bodies.multimesh, trails.multimesh]:
		multimesh.set_instance_custom_data(slot, custom_data)


func _write_slot_transform(slot: int, flight: SoulMoteFlight) -> void:
	var transform := flight.packed_transform()

	for multimesh: MultiMesh in [bodies.multimesh, trails.multimesh]:
		multimesh.set_instance_transform_2d(slot, transform)


func _wake() -> void:
	if is_processing():
		return

	# Nothing is in flight, so the clock restarts near zero and keeps the shader's time precise.
	_clock = 0.0
	_last_arrival = 0.0

	_retire_used_slots()
	_steered.clear()

	if _has_catcher():
		_catcher_current = catcher.global_position
		_catcher_previous = _catcher_current

	_set_flying(true)


# A landed slot keeps its old spawn time, which a restarted clock would bring back into flight.
func _retire_used_slots() -> void:
	var unused := _unused_flight()

	for slot in _slots_used:
		_write_slot_data(slot, unused)

	_slots_used = 0
	_next_slot = 0


func _set_flying(is_flying: bool) -> void:
	set_physics_process(is_flying)
	set_process(is_flying)

	for drawer in _drawers():
		drawer.visible = is_flying


func _build_multimesh(mesh: ArrayMesh) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = capacity

	# The transforms hold flight data rather than placements, so culling reads this square instead.
	multimesh.custom_aabb = AABB(
		Vector3(-DRAW_REACH, -DRAW_REACH, -1.0), Vector3(DRAW_REACH * 2.0, DRAW_REACH * 2.0, 2.0)
	)

	var unused := _unused_flight()

	for slot in capacity:
		multimesh.set_instance_transform_2d(slot, unused.packed_transform())
		multimesh.set_instance_custom_data(slot, unused.packed_custom_data())

	return multimesh


func _build_quad() -> ArrayMesh:
	var vertices := PackedVector2Array(QUAD_CORNERS)
	var uvs := PackedVector2Array()

	for corner in QUAD_CORNERS:
		uvs.append(corner + Vector2(0.5, 0.5))

	return _build_mesh(
		Mesh.PRIMITIVE_TRIANGLES, vertices, uvs, PackedInt32Array([0, 1, 2, 0, 2, 3])
	)


# Each vertex holds how far along the trail it sits in x and its side in y, for the shader.
func _build_strip() -> ArrayMesh:
	var vertices := PackedVector2Array()
	var last_point := trail_points - 1

	for point_index in trail_points:
		var along := float(point_index) / last_point

		vertices.append(Vector2(along, -1.0))
		vertices.append(Vector2(along, 1.0))

	return _build_mesh(
		Mesh.PRIMITIVE_TRIANGLE_STRIP, vertices, PackedVector2Array(), PackedInt32Array()
	)


func _build_mesh(
	primitive: Mesh.PrimitiveType,
	vertices: PackedVector2Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array
) -> ArrayMesh:
	var colours := PackedColorArray()
	colours.resize(vertices.size())
	colours.fill(Color.WHITE)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colours

	if not uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uvs

	if not indices.is_empty():
		arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(primitive, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)

	return mesh
