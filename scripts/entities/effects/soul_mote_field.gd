## Flies soul motes on curves the GPU draws, so a flying mote costs the CPU nothing.
## The shaders draw in global space, so the field and its drawers stay at the origin.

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

@export_group("Launch")
## How far a launched mote's curve bows out along its launch direction, as a share of its trip.
@export_range(0.0, 2.0) var launch_bow := 0.5

@export_group("Trail")
## How many points each trail strip holds, tail to head.
@export_range(2, 64) var trail_points := 12

## The catcher burst motes fly to, set by the court once the paddle spawns.
var catcher: SoulCatcher

var _clock := 0.0
var _last_arrival := 0.0
var _next_slot := 0
var _slots_used := 0
var _landings := SoulLandingSchedule.new()
var _flights: Array[SlotFlight] = []
var _catcher_previous := Vector2.ZERO
var _catcher_current := Vector2.ZERO
var _materials: Array[ShaderMaterial] = []


## One mote's flight in its slot, the same data the shaders read, and the handle callers keep.
class SlotFlight:
	var slot := 0
	var soul_value := 0
	var curve: SoulMoteCurve
	var spawn_time := UNUSED_SPAWN_TIME
	var seconds := 1.0
	var follows_catcher := false
	var drift_share := 0.0

	func _init(
		flight_slot: int,
		carried_soul: int,
		flight_curve: SoulMoteCurve,
		flight_spawn_time: float,
		flight_seconds: float,
		is_following_catcher: bool,
		flight_drift_share := 0.0
	) -> void:
		slot = flight_slot
		soul_value = carried_soul
		curve = flight_curve
		spawn_time = flight_spawn_time
		seconds = flight_seconds
		follows_catcher = is_following_catcher
		drift_share = flight_drift_share

	func arrival_time() -> float:
		return spawn_time + seconds

	## How far along its curve the mote is at [param clock], 0 at its start to 1 at its end.
	func progress_at(clock: float) -> float:
		return clampf((clock - spawn_time) / seconds, 0.0, 1.0)

	func packed_transform() -> Transform2D:
		return Transform2D(curve.start, curve.end, Vector2(spawn_time, seconds))

	func packed_custom_data() -> Color:
		return Color(curve.control.x, curve.control.y, 1.0 if follows_catcher else 0.0, drift_share)


func _ready() -> void:
	var instances := _build_multimesh(_build_quad())

	bodies.multimesh = instances
	glows.multimesh = instances
	trails.multimesh = _build_multimesh(_build_strip())

	_flights.resize(capacity)

	for drawer in _drawers():
		_materials.append(drawer.material as ShaderMaterial)

	_set_flying(false)


func _physics_process(_delta: float) -> void:
	if _has_catcher():
		_catcher_previous = _catcher_current
		_catcher_current = catcher.global_position


func _process(delta: float) -> void:
	_clock += delta

	for shader_material: ShaderMaterial in _materials:
		shader_material.set_shader_parameter(&"now", _clock)
		shader_material.set_shader_parameter(&"catcher_position", _catcher_position())

	var landed_soul := _landings.land_due(_clock)

	if landed_soul > 0:
		souls_landed.emit(landed_soul)
		motes_landed.emit()

	if _landings.is_empty() and _clock >= _last_arrival:
		_set_flying(false)


## Adds a burst mote at global [param start] that drifts along [param heading], then flies home.
func release(soul_value: int, start: Vector2, heading: Vector2) -> void:
	assert(catcher != null, "SoulMoteField was released into before the court wired its catcher")

	_wake()

	var drift_point := start + heading * drift_distance
	var seconds := attract_delay + drift_point.distance_to(_catcher_current) / attract_speed

	var drift_share := attract_delay / seconds

	# A burst mote ends on the catcher, so its fixed end goes unread.
	var curve := SoulMoteCurve.new(start, drift_point, start)

	_launch_slot(soul_value, curve, seconds, true, drift_share)
	_landings.book(_clock + seconds, soul_value)


## Flies a mote of [param soul_value] from [param start] to a fixed [param end] at [param speed].
## It sets off [param launch_angle] radians off the straight line and bows out along that heading.
func launch(
	soul_value: int, start: Vector2, end: Vector2, launch_angle: float, speed: float
) -> SlotFlight:
	_wake()

	var launch_direction := (end - start).normalized().rotated(launch_angle)
	var bow_distance := start.distance_to(end) * launch_bow
	var curve := SoulMoteCurve.new(start, start + launch_direction * bow_distance, end)

	return _launch_slot(soul_value, curve, curve.length_estimate() / speed, false)


## Turns [param flight] from where it is drawn now and flies it to [param end], as launch does.
func redirect(flight: SlotFlight, end: Vector2, launch_angle: float, speed: float) -> SlotFlight:
	var turning_point := _position_of(flight)

	if _is_drawing(flight):
		_write_slot_data(flight.slot, _unused_flight())

	return launch(flight.soul_value, turning_point, end, launch_angle, speed)


## Whether [param flight] reached its end, or lost its slot to a newer mote.
func has_landed(flight: SlotFlight) -> bool:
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


func _unused_flight() -> SlotFlight:
	var nowhere := SoulMoteCurve.new(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)

	return SlotFlight.new(-1, 0, nowhere, UNUSED_SPAWN_TIME, 1.0, false)


func _is_drawing(flight: SlotFlight) -> bool:
	return _flights[flight.slot] == flight


func _position_of(flight: SlotFlight) -> Vector2:
	var curve := flight.curve
	var progress := flight.progress_at(_clock)

	if flight.follows_catcher:
		curve = curve.ending_at(_homed_end(flight, progress))

	# A landed flight's spawn time may belong to a clock that has since restarted.
	if has_landed(flight):
		return curve.end

	return curve.point_at(progress)


func _homed_end(flight: SlotFlight, progress: float) -> Vector2:
	var homing := SoulMoteCurve.homing_at(progress, flight.drift_share)

	return flight.curve.control.lerp(_catcher_position(), homing)


func _launch_slot(
	soul_value: int, curve: SoulMoteCurve, seconds: float, follows_catcher: bool, drift_share := 0.0
) -> SlotFlight:
	var flight := SlotFlight.new(
		_next_slot, soul_value, curve, _clock, seconds, follows_catcher, drift_share
	)
	var colour := SoulMath.colour_for(soul_value)

	_write_slot_data(flight.slot, flight)

	for multimesh: MultiMesh in [bodies.multimesh, trails.multimesh]:
		multimesh.set_instance_color(flight.slot, colour)

	_last_arrival = maxf(_last_arrival, flight.arrival_time())
	_next_slot = (_next_slot + 1) % capacity
	_slots_used = mini(_slots_used + 1, capacity)

	return flight


func _write_slot_data(slot: int, flight: SlotFlight) -> void:
	_flights[slot] = flight

	for multimesh: MultiMesh in [bodies.multimesh, trails.multimesh]:
		multimesh.set_instance_transform_2d(slot, flight.packed_transform())
		multimesh.set_instance_custom_data(slot, flight.packed_custom_data())


func _wake() -> void:
	if is_processing():
		return

	# Nothing is in flight, so the clock restarts near zero and keeps the shader's time precise.
	_clock = 0.0
	_last_arrival = 0.0

	_retire_used_slots()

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
