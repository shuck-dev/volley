## Flies burst soul motes on curves the GPU draws, so a flying mote costs the CPU nothing.
## The shaders draw in global space, so the field and its drawers stay at the origin.

class_name SoulMoteField
extends Node2D

## Emitted once per frame with the soul of every mote whose flight ended in it.
signal souls_landed(soul: int)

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

@export_group("Flight")
## Seconds a mote spends drifting out before it turns for the catcher.
@export_range(0.1, 10.0) var attract_delay := 2.0

## Speed in pixels per second a mote closes on the catcher once it turns.
@export var attract_speed := 500.0

## How far in pixels a mote drifts out on its opening heading.
@export var drift_distance := 200.0

@export_group("Trail")
## How many points each trail strip holds, tail to head.
@export_range(2, 64) var trail_points := 12

## The catcher the motes fly to, set by the court once the paddle spawns.
var catcher: SoulCatcher

var _clock := 0.0
var _next_slot := 0
var _slots_used := 0
var _landings := SoulLandingSchedule.new()
var _catcher_previous := Vector2.ZERO
var _catcher_current := Vector2.ZERO
var _materials: Array[ShaderMaterial] = []


func _ready() -> void:
	var instances := _build_multimesh(_build_quad())

	bodies.multimesh = instances
	glows.multimesh = instances
	trails.multimesh = _build_multimesh(_build_strip())

	for drawer in _drawers():
		_materials.append(drawer.material as ShaderMaterial)

	_set_flying(false)


func _physics_process(_delta: float) -> void:
	if _has_catcher():
		_catcher_previous = _catcher_current
		_catcher_current = catcher.global_position


func _process(delta: float) -> void:
	_clock += delta

	var fraction: float = Engine.get_physics_interpolation_fraction()
	var catcher_position := _catcher_previous.lerp(_catcher_current, fraction)

	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"now", _clock)
		material.set_shader_parameter(&"catcher_position", catcher_position)

	var landed_soul := _landings.land_due(_clock)

	if landed_soul > 0:
		souls_landed.emit(landed_soul)

	if _landings.is_empty():
		_set_flying(false)


## Adds a mote at global [param start] that drifts along [param heading], then flies home.
func release(soul_value: int, start: Vector2, heading: Vector2) -> void:
	assert(catcher != null, "SoulMoteField was released into before the court wired its catcher")

	if _landings.is_empty():
		_start_flying()

	var drift_point := start + heading * drift_distance
	var flight_seconds := attract_delay + drift_point.distance_to(_catcher_current) / attract_speed

	_write_slot(
		_pack_flight(start, drift_point, _clock, flight_seconds), SoulMote.colour_for(soul_value)
	)
	_landings.book(_clock + flight_seconds, soul_value)


## How many motes have soul still to land, which can pass [member capacity] while fewer draw.
func mote_count() -> int:
	return _landings.size()


# The shaders read a mote's flight out of its instance transform, which holds full precision.
# The renderer hands colour and custom data over as half floats, too coarse for times.
static func _pack_flight(
	start: Vector2, drift_point: Vector2, spawn_time: float, flight_seconds: float
) -> Transform2D:
	return Transform2D(start, drift_point, Vector2(spawn_time, flight_seconds))


func _drawers() -> Array[MultiMeshInstance2D]:
	return [bodies, glows, trails]


func _has_catcher() -> bool:
	return is_instance_valid(catcher) and catcher.is_inside_tree()


func _write_slot(flight: Transform2D, colour: Color) -> void:
	for multimesh: MultiMesh in [bodies.multimesh, trails.multimesh]:
		multimesh.set_instance_transform_2d(_next_slot, flight)
		multimesh.set_instance_color(_next_slot, colour)

	_next_slot = (_next_slot + 1) % capacity
	_slots_used = maxi(_slots_used, _next_slot if _next_slot > 0 else capacity)


func _start_flying() -> void:
	# Nothing is in flight, so the clock restarts near zero and keeps the shader's time precise.
	_clock = 0.0

	_retire_used_slots()

	if _has_catcher():
		_catcher_current = catcher.global_position
		_catcher_previous = _catcher_current

	_set_flying(true)


# A landed slot keeps its old spawn time, which a restarted clock would bring back into flight.
func _retire_used_slots() -> void:
	var unused := _pack_flight(Vector2.ZERO, Vector2.ZERO, UNUSED_SPAWN_TIME, 1.0)

	for slot in _slots_used:
		bodies.multimesh.set_instance_transform_2d(slot, unused)
		trails.multimesh.set_instance_transform_2d(slot, unused)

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
	multimesh.mesh = mesh
	multimesh.instance_count = capacity

	# The transforms hold flight data rather than placements, so culling reads this square instead.
	multimesh.custom_aabb = AABB(
		Vector3(-DRAW_REACH, -DRAW_REACH, -1.0), Vector3(DRAW_REACH * 2.0, DRAW_REACH * 2.0, 2.0)
	)

	var unused := _pack_flight(Vector2.ZERO, Vector2.ZERO, UNUSED_SPAWN_TIME, 1.0)

	for slot in capacity:
		multimesh.set_instance_transform_2d(slot, unused)

	return multimesh


func _build_quad() -> ArrayMesh:
	var vertices := PackedVector2Array(QUAD_CORNERS)
	var uvs := PackedVector2Array()

	for corner in QUAD_CORNERS:
		uvs.append(corner + Vector2(0.5, 0.5))

	return _build_mesh(vertices, uvs, PackedInt32Array([0, 1, 2, 0, 2, 3]))


# Each vertex holds how far along the trail it sits in x and its side in y, for the shader.
func _build_strip() -> ArrayMesh:
	var vertices := PackedVector2Array()
	var indices := PackedInt32Array()
	var last_point := trail_points - 1

	for point_index in trail_points:
		var along := float(point_index) / last_point

		vertices.append(Vector2(along, -1.0))
		vertices.append(Vector2(along, 1.0))

	for segment_index in last_point:
		var near := segment_index * 2

		indices.append_array([near, near + 1, near + 2, near + 1, near + 3, near + 2])

	return _build_mesh(vertices, PackedVector2Array(), indices)


func _build_mesh(
	vertices: PackedVector2Array, uvs: PackedVector2Array, indices: PackedInt32Array
) -> ArrayMesh:
	var colours := PackedColorArray()
	colours.resize(vertices.size())
	colours.fill(Color.WHITE)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices

	if not uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uvs

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES
	)

	return mesh
