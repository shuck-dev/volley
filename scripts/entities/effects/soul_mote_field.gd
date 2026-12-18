## Flies burst soul motes on curves the GPU draws, so a flying mote costs the CPU nothing.
## Each mote's soul lands on a schedule, when its curve ends on the catcher.

class_name SoulMoteField
extends Node2D

## Emitted once per frame with the soul of every mote whose flight ended in it.
signal souls_landed(soul: int)

## A spawn time this far back keeps an unused instance hidden.
const UNUSED_SPAWN_TIME := -1000.0

const QUAD_CORNERS: Array[Vector2] = [
	Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)
]

## Draws every mote's body.
@export var bodies: MultiMeshInstance2D

## Draws every mote's additive halo, sharing the bodies' instances.
@export var glows: MultiMeshInstance2D

## Draws every mote's additive trail.
@export var trails: MultiMeshInstance2D

@export_group("Flight")
## Seconds a mote spends drifting out before it turns for the catcher.
@export var attract_delay := 2.0

## Speed in pixels per second a mote closes on the catcher once it turns.
@export var attract_speed := 500.0

## How far in pixels a mote drifts out on its opening heading.
@export var drift_distance := 200.0

## Most motes drawn at once, past which the oldest stops drawing while its soul still lands.
@export var capacity := 2048

@export_group("Body")
## Width in pixels a mote's body draws at.
@export var body_size := 15.36

@export_group("Glow")
## Width in pixels a mote's halo draws at.
@export var glow_size := 32.0

@export_group("Trail")
## How many points each trail strip holds, tail to head.
@export var trail_points := 12

## The catcher the motes fly to.
var catcher: SoulCatcher

var _clock := 0.0
var _next_slot := 0
var _slots_used := 0
var _arrivals := PackedFloat64Array()
var _arrival_souls := PackedInt64Array()
var _catcher_previous := Vector2.ZERO
var _catcher_current := Vector2.ZERO
var _materials: Array[ShaderMaterial] = []


func _ready() -> void:
	var instances := _build_multimesh(_build_quad())
	var trail_instances := _build_multimesh(_build_strip())

	bodies.multimesh = instances
	glows.multimesh = instances
	trails.multimesh = trail_instances

	for drawer: MultiMeshInstance2D in [bodies, glows, trails]:
		_materials.append(drawer.material as ShaderMaterial)

	(bodies.material as ShaderMaterial).set_shader_parameter(&"size", body_size)
	(glows.material as ShaderMaterial).set_shader_parameter(&"size", glow_size)

	_set_flying(false)


func _physics_process(_delta: float) -> void:
	if is_instance_valid(catcher) and catcher.is_inside_tree():
		_catcher_previous = _catcher_current
		_catcher_current = catcher.global_position


func _process(delta: float) -> void:
	_clock += delta

	var fraction: float = Engine.get_physics_interpolation_fraction()
	var catcher_position := _catcher_previous.lerp(_catcher_current, fraction)

	for material in _materials:
		material.set_shader_parameter(&"now", _clock)
		material.set_shader_parameter(&"catcher_position", catcher_position)

	_land_arrivals()

	if _arrivals.is_empty():
		_set_flying(false)


## Adds a mote at global [param start] that drifts along [param heading], then flies home.
func release(soul_value: int, start: Vector2, heading: Vector2) -> void:
	assert(catcher != null, "SoulMoteField was released into before the court wired its catcher")

	if _arrivals.is_empty():
		_start_flying()

	var drift_point := start + heading * drift_distance
	var flight_seconds := attract_delay + drift_point.distance_to(_catcher_current) / attract_speed
	var flight := Transform2D(start, drift_point, Vector2(_clock, flight_seconds))
	var colour := SoulMote.colour_for(soul_value)

	bodies.multimesh.set_instance_transform_2d(_next_slot, flight)
	bodies.multimesh.set_instance_color(_next_slot, colour)
	trails.multimesh.set_instance_transform_2d(_next_slot, flight)
	trails.multimesh.set_instance_color(_next_slot, colour)
	_next_slot = (_next_slot + 1) % capacity
	_slots_used = maxi(_slots_used, _next_slot if _next_slot > 0 else capacity)

	_schedule(_clock + flight_seconds, soul_value)


## How many motes are in flight.
func mote_count() -> int:
	return _arrivals.size()


func _start_flying() -> void:
	# Nothing is in flight, so the clock restarts near zero and keeps the shader's time precise.
	_clock = 0.0

	_retire_used_slots()

	if is_instance_valid(catcher):
		_catcher_current = catcher.global_position
		_catcher_previous = _catcher_current

	_set_flying(true)


# A landed slot keeps its old spawn time, which a restarted clock would bring back into flight.
func _retire_used_slots() -> void:
	var unused := Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2(UNUSED_SPAWN_TIME, 1.0))

	for slot in _slots_used:
		bodies.multimesh.set_instance_transform_2d(slot, unused)
		trails.multimesh.set_instance_transform_2d(slot, unused)

	_slots_used = 0
	_next_slot = 0


func _set_flying(is_flying: bool) -> void:
	set_physics_process(is_flying)
	set_process(is_flying)

	bodies.visible = is_flying
	glows.visible = is_flying
	trails.visible = is_flying


# Arrivals stay sorted, so the motes due this frame are always at the front.
func _schedule(arrival: float, soul_value: int) -> void:
	var index := _arrivals.bsearch(arrival, false)

	_arrivals.insert(index, arrival)
	_arrival_souls.insert(index, soul_value)


func _land_arrivals() -> void:
	var landed_count := _arrivals.bsearch(_clock, false)

	if landed_count == 0:
		return

	var landed_soul := 0

	for arrival_index in landed_count:
		landed_soul += _arrival_souls[arrival_index]

	_arrivals = _arrivals.slice(landed_count)
	_arrival_souls = _arrival_souls.slice(landed_count)

	souls_landed.emit(landed_soul)


func _build_multimesh(mesh: ArrayMesh) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = capacity

	var unused := Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2(UNUSED_SPAWN_TIME, 1.0))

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

	return _build_mesh(vertices, PackedVector2Array(vertices), indices)


func _build_mesh(
	vertices: PackedVector2Array, uvs: PackedVector2Array, indices: PackedInt32Array
) -> ArrayMesh:
	var colours := PackedColorArray()
	colours.resize(vertices.size())
	colours.fill(Color.WHITE)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES
	)

	return mesh
