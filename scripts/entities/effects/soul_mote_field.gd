## Flies every burst soul mote as data and draws them all in a few draw calls.
## A big payout then costs no nodes and no physics bodies.

class_name SoulMoteField
extends Node2D

## Emitted once per physics tick with the soul of every mote that landed in it.
signal souls_landed(soul: int)

## Speed in pixels per second a mote leaves at.
const BURST_SPEED := 180.0

## Speed in pixels per second a mote eases down to before it starts homing.
const BURST_END_SPEED := 20.0

const SEGMENTS_PER_TRAIL := SoulMote.TRAIL_LENGTH - 1
const VERTICES_PER_POINT := 2
const VERTICES_PER_TRAIL := SoulMote.TRAIL_LENGTH * VERTICES_PER_POINT

## Two triangles make each quad between neighbouring trail points.
const INDICES_PER_SEGMENT := 6
const INDICES_PER_TRAIL := SEGMENTS_PER_TRAIL * INDICES_PER_SEGMENT

## The additive layer over the bodies that the glows and trails draw on.
@export var glow_layer: Node2D

@export_group("Flight")
## Seconds a mote drifts on its opening heading before it starts homing.
@export var attract_delay := 2.0

## Speed in pixels per second a mote travels at once it is homing.
@export var attract_speed := 500.0

## How fast a homing mote's heading turns toward the catcher, in degrees per second.
@export var turn_degrees_per_second := 240.0

## Radius in pixels of the circle a mote lands with.
@export var landing_radius := 8.0

@export_group("Body")
## The sprite each mote's body draws, tinted by its denomination.
@export var body_texture: Texture2D

## Scale the body sprite draws at.
@export var body_scale := 0.03

@export_group("Glow")
## The additive halo drawn over each mote, tinted by its denomination.
@export var glow_texture: Texture2D

## Scale the halo draws at.
@export var glow_scale := 0.5

@export_group("Trail")
## Width in pixels of a trail at the mote, tapering to nothing at its tail.
@export var trail_width := 10.0

## The catcher the motes fly to.
var catcher: SoulCatcher

var _motes: Array[Mote] = []
var _landing_shape := CircleShape2D.new()

# Reused every frame, so the trails cost no allocation while the count holds.
var _trail_points := PackedVector2Array()
var _trail_colours := PackedColorArray()
var _trail_indices := PackedInt32Array()
var _trail_taper := PackedFloat32Array()
var _drawn_positions := PackedVector2Array()


## One mote in flight, positioned in global space.
class Mote:
	var soul_value := 0
	var colour := Color.WHITE
	var position := Vector2.ZERO
	var previous_position := Vector2.ZERO
	var heading := Vector2.RIGHT
	var speed := BURST_SPEED
	var age := 0.0
	var trail := PackedVector2Array()

	func _init(carried_soul: int, start: Vector2, start_heading: Vector2) -> void:
		soul_value = carried_soul
		colour = SoulMote.colour_for(carried_soul)
		position = start
		previous_position = start
		heading = start_heading

		# A full-length trail from the start keeps every strip the same shape.
		trail.resize(SoulMote.TRAIL_LENGTH)
		trail.fill(start)


func _ready() -> void:
	_landing_shape.radius = landing_radius

	_trail_taper.resize(SoulMote.TRAIL_LENGTH)

	for point_index in SoulMote.TRAIL_LENGTH:
		_trail_taper[point_index] = float(point_index) / SEGMENTS_PER_TRAIL

	glow_layer.draw.connect(_draw_glow_layer)

	_set_flying(false)


func _physics_process(delta: float) -> void:
	if not _has_catcher():
		_land_all()

		return

	var landed_soul := 0

	# Walks backwards so a landed mote can be removed in place.
	for mote_index in range(_motes.size() - 1, -1, -1):
		var mote: Mote = _motes[mote_index]

		_fly(mote, delta)

		if catcher.catches(mote.position, _landing_shape):
			landed_soul += mote.soul_value
			_motes.remove_at(mote_index)

	if landed_soul > 0:
		souls_landed.emit(landed_soul)


func _process(_delta: float) -> void:
	var fraction: float = Engine.get_physics_interpolation_fraction()

	_drawn_positions.resize(_motes.size())

	for mote_index in _motes.size():
		var mote: Mote = _motes[mote_index]
		_drawn_positions[mote_index] = mote.previous_position.lerp(mote.position, fraction)

	queue_redraw()
	glow_layer.queue_redraw()

	if _motes.is_empty():
		_set_flying(false)


func _draw() -> void:
	if not _has_drawn_positions():
		return

	_draw_bodies()


## Adds a mote at [param start] in global space that leaves along [param heading] before homing.
func release(soul_value: int, start: Vector2, heading: Vector2) -> void:
	# A catcher lost later still pays out through _land_all, so only a missing wire fails here.
	assert(catcher != null, "SoulMoteField was released into before the court wired its catcher")

	_motes.append(Mote.new(soul_value, start, heading))
	_set_flying(true)


## How many motes are in flight.
func mote_count() -> int:
	return _motes.size()


func _has_catcher() -> bool:
	return is_instance_valid(catcher) and catcher.is_inside_tree()


# Losing the catcher mid-flight still pays out, so no soul is lost with it.
func _land_all() -> void:
	var landed_soul := 0

	for mote in _motes:
		landed_soul += mote.soul_value

	_motes.clear()

	if landed_soul > 0:
		souls_landed.emit(landed_soul)


# A redraw the engine asks for before the next process step finds the positions a frame stale.
func _has_drawn_positions() -> bool:
	return not _motes.is_empty() and _drawn_positions.size() == _motes.size()


func _set_flying(is_flying: bool) -> void:
	set_physics_process(is_flying)
	set_process(is_flying)


func _fly(mote: Mote, delta: float) -> void:
	mote.previous_position = mote.position
	mote.age += delta

	if mote.age >= attract_delay:
		mote.heading = SoulMote.steered_heading(
			mote.heading,
			mote.position,
			catcher.global_position,
			delta,
			mote.speed,
			turn_degrees_per_second
		)
		mote.speed = move_toward(mote.speed, attract_speed, attract_speed * delta)
	else:
		mote.speed = lerpf(BURST_SPEED, BURST_END_SPEED, mote.age / attract_delay)

	mote.position += mote.heading * mote.speed * delta
	mote.trail.remove_at(0)
	mote.trail.append(mote.position)


# The layer is redrawn alongside the field, so the engine clears its canvas item each frame.
func _draw_glow_layer() -> void:
	if not _has_drawn_positions():
		return

	_draw_trails()
	_draw_glows()


# Every strip goes in one triangle array, as each polygon is its own draw call.
func _draw_trails() -> void:
	var mote_total := _motes.size()

	_trail_points.resize(mote_total * VERTICES_PER_TRAIL)
	_trail_colours.resize(mote_total * VERTICES_PER_TRAIL)
	_size_trail_indices(mote_total)

	for mote_index in mote_total:
		_write_trail(
			_motes[mote_index], _drawn_positions[mote_index], mote_index * VERTICES_PER_TRAIL
		)

	RenderingServer.canvas_item_add_triangle_array(
		glow_layer.get_canvas_item(), _trail_indices, _trail_points, _trail_colours
	)


# The head point follows the drawn mote rather than its last physics tick.
func _write_trail(mote: Mote, head: Vector2, first_vertex: int) -> void:
	var half_width := trail_width * 0.5
	var vertex := first_vertex
	var previous_point: Vector2 = mote.trail[0]

	for point_index in SoulMote.TRAIL_LENGTH:
		var taper: float = _trail_taper[point_index]
		var point: Vector2 = head if point_index == SEGMENTS_PER_TRAIL else mote.trail[point_index]
		var offset := (point - previous_point).orthogonal().normalized() * half_width * taper
		var faded := Color(mote.colour, mote.colour.a * taper)

		_trail_points[vertex] = point + offset
		_trail_points[vertex + 1] = point - offset
		_trail_colours[vertex] = faded
		_trail_colours[vertex + 1] = faded

		vertex += VERTICES_PER_POINT
		previous_point = point


# Each strip's indices depend only on its place in the array, so the array grows and truncates.
func _size_trail_indices(trail_total: int) -> void:
	var built := _trail_indices.size()
	var needed := trail_total * INDICES_PER_TRAIL

	_trail_indices.resize(needed)

	for index_start in range(built, needed, INDICES_PER_SEGMENT):
		var segment: int = index_start / INDICES_PER_SEGMENT
		var trail_start: int = (segment / SEGMENTS_PER_TRAIL) * VERTICES_PER_TRAIL
		var near_left: int = trail_start + (segment % SEGMENTS_PER_TRAIL) * VERTICES_PER_POINT
		var near_right := near_left + 1
		var far_left := near_left + VERTICES_PER_POINT
		var far_right := far_left + 1

		_trail_indices[index_start] = near_left
		_trail_indices[index_start + 1] = near_right
		_trail_indices[index_start + 2] = far_left
		_trail_indices[index_start + 3] = near_right
		_trail_indices[index_start + 4] = far_right
		_trail_indices[index_start + 5] = far_left


func _draw_glows() -> void:
	var glow_size: Vector2 = glow_texture.get_size() * glow_scale

	for mote_index in _motes.size():
		var glow_rect := Rect2(_drawn_positions[mote_index] - glow_size * 0.5, glow_size)

		glow_layer.draw_texture_rect(glow_texture, glow_rect, false, _motes[mote_index].colour)


func _draw_bodies() -> void:
	var body_size: Vector2 = body_texture.get_size() * body_scale

	for mote_index in _motes.size():
		var body_rect := Rect2(_drawn_positions[mote_index] - body_size * 0.5, body_size)

		draw_texture_rect(body_texture, body_rect, false, _motes[mote_index].colour)
