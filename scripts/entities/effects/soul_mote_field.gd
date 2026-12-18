## Flies every burst soul mote as data and draws them all in a few draw calls.
## A big payout then costs no nodes and no physics bodies.

class_name SoulMoteField
extends Node2D

## Emitted once per physics tick with the soul of every mote that landed in it.
signal souls_landed(soul: int)

## Speed in pixels per second a mote leaves at.
## It eases down to [constant BURST_END_SPEED] before homing.
const BURST_SPEED := 180.0
const BURST_END_SPEED := 20.0

## How many positions a trail keeps.
const TRAIL_LENGTH := 12

## The additive layer behind the bodies that the glows and trails draw on.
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
@export var body_texture: Texture2D
@export var body_scale := 0.03

@export_group("Glow")
@export var glow_texture: Texture2D
@export var glow_scale := 0.5

@export_group("Trail")
## Width in pixels of a trail at the mote, tapering to nothing at its tail.
@export var trail_width := 10.0

## The catcher the motes fly to.
var catcher: SoulCatcher

var _motes: Array[Mote] = []
var _landing_shape := CircleShape2D.new()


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


func _ready() -> void:
	_landing_shape.radius = landing_radius

	_set_flying(false)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(catcher):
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
	queue_redraw()

	if _motes.is_empty():
		_set_flying(false)


func _draw() -> void:
	var glow_item: RID = glow_layer.get_canvas_item()

	RenderingServer.canvas_item_clear(glow_item)

	if _motes.is_empty():
		return

	var fraction: float = Engine.get_physics_interpolation_fraction()
	var drawn_positions := PackedVector2Array()

	for mote in _motes:
		drawn_positions.append(mote.previous_position.lerp(mote.position, fraction))

	_draw_trails(glow_item, drawn_positions)
	_draw_glows(glow_item, drawn_positions)
	_draw_bodies(drawn_positions)


## Adds a mote at [param start] in global space that leaves along [param heading] before homing.
func release(soul_value: int, start: Vector2, heading: Vector2) -> void:
	var mote := Mote.new()
	mote.soul_value = soul_value
	mote.colour = SoulMote.colour_for(soul_value)
	mote.position = start
	mote.previous_position = start
	mote.heading = heading

	_motes.append(mote)
	_set_flying(true)


## How many motes are in flight.
func mote_count() -> int:
	return _motes.size()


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
	mote.trail.append(mote.position)

	if mote.trail.size() > TRAIL_LENGTH:
		mote.trail.remove_at(0)


# Every strip goes in one triangle array, as each polygon is its own draw call.
func _draw_trails(glow_item: RID, drawn_positions: PackedVector2Array) -> void:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()

	for mote_index in _motes.size():
		var mote: Mote = _motes[mote_index]

		if mote.trail.size() < 2:
			continue

		_add_trail_strip(
			mote.trail, drawn_positions[mote_index], mote.colour, points, colours, indices
		)

	if indices.is_empty():
		return

	RenderingServer.canvas_item_add_triangle_array(glow_item, indices, points, colours)


# The head point follows the drawn mote rather than its last physics tick.
func _add_trail_strip(
	trail: PackedVector2Array,
	head: Vector2,
	colour: Color,
	points: PackedVector2Array,
	colours: PackedColorArray,
	indices: PackedInt32Array
) -> void:
	var first_vertex := points.size()
	var last_index := trail.size() - 1

	for point_index in trail.size():
		var along := float(point_index) / last_index
		var point: Vector2 = head if point_index == last_index else trail[point_index]
		var segment_start := mini(point_index, last_index - 1)
		var segment_end: Vector2 = (
			head if segment_start + 1 == last_index else trail[segment_start + 1]
		)
		var direction := segment_end - trail[segment_start]
		var offset := direction.orthogonal().normalized() * trail_width * 0.5 * along
		var faded := Color(colour, colour.a * along)

		points.append(point + offset)
		points.append(point - offset)
		colours.append(faded)
		colours.append(faded)

	for segment_index in last_index:
		var corner := first_vertex + segment_index * 2

		indices.append_array([corner, corner + 1, corner + 2, corner + 1, corner + 3, corner + 2])


func _draw_glows(glow_item: RID, drawn_positions: PackedVector2Array) -> void:
	var glow_size: Vector2 = glow_texture.get_size() * glow_scale

	for mote_index in _motes.size():
		var glow_rect := Rect2(drawn_positions[mote_index] - glow_size * 0.5, glow_size)

		RenderingServer.canvas_item_add_texture_rect(
			glow_item, glow_rect, glow_texture.get_rid(), false, _motes[mote_index].colour
		)


func _draw_bodies(drawn_positions: PackedVector2Array) -> void:
	var body_size: Vector2 = body_texture.get_size() * body_scale

	for mote_index in _motes.size():
		var body_rect := Rect2(drawn_positions[mote_index] - body_size * 0.5, body_size)

		draw_texture_rect(body_texture, body_rect, false, _motes[mote_index].colour)
