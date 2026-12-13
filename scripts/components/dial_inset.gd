## A magnified circle that grows out of a small spot, joined to it by leader lines.
## Its children draw what the circle magnifies.

class_name DialInset
extends Node2D

const _SPOT_RADIUS: float = 3.6

## The marker on the small spot this inset magnifies.
@export var dial_point: Marker2D

@export_group("Circle")
## The inset circle's radius in pixels.
@export var radius: float = 54.0

## The machine's panel, seen through the inset.
@export var panel_colour: Color = Color(0.24, 0.28, 0.33)

## The rim and leader lines.
@export var ink_colour: Color = Color(0.16, 0.18, 0.23)

@export_group("Motion")
## How long the inset takes to grow out of the spot, in seconds.
@export var open_seconds: float = 0.18

## How long the inset takes to shrink back into the spot, in seconds.
@export var close_seconds: float = 0.1

## The inset's scale while it sits shrunk into the spot.
@export var closed_scale: float = 0.08

var _is_open: bool = false
var _rest_position: Vector2
var _rest_offset: Vector2
var _open_tween: Tween


func _ready() -> void:
	_rest_offset = position - dial_point.position
	_rest_position = position
	visible = false

	set_notify_local_transform(true)


# The leader lines run to the small spot in local space, so they redraw as the inset moves.
func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
		queue_redraw()


func _draw() -> void:
	_draw_leader_lines()
	draw_circle(Vector2.ZERO, radius, panel_colour, true, -1.0, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, ink_colour, 3.0, true)


## The inset's resting place: the offset the scene authored, from wherever its marker now sits.
func rest_position() -> Vector2:
	return dial_point.position + _rest_offset


## Follows the marker after the machine it magnifies changes size.
func follow_marker() -> void:
	_rest_position = rest_position()

	if _is_open and (_open_tween == null or not _open_tween.is_running()):
		position = _rest_position


## Grows the inset out of the small spot into view, or shrinks it back into the spot.
func set_open(open: bool) -> void:
	if open == _is_open:
		return

	_is_open = open

	if _open_tween != null:
		_open_tween.kill()

	_rest_position = rest_position()

	var spot_position: Vector2 = get_transform() * to_local(dial_point.global_position)

	_open_tween = create_tween().set_parallel()

	if open:
		if not visible:
			position = spot_position
			scale = Vector2.ONE * closed_scale

		visible = true

		_open_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_open_tween.tween_property(self, "position", _rest_position, open_seconds)
		_open_tween.tween_property(self, "scale", Vector2.ONE, open_seconds)

		return

	_open_tween.tween_property(self, "position", spot_position, close_seconds)
	_open_tween.tween_property(self, "scale", Vector2.ONE * closed_scale, close_seconds)
	_open_tween.chain().tween_callback(hide)


## Whether a world point lies over the open inset circle.
func contains_point(world_position: Vector2) -> bool:
	return _is_open and to_local(world_position).length() <= radius


# The lines run along the outer tangents of the spot and the inset, so the cone opens evenly.
func _draw_leader_lines() -> void:
	var spot_centre: Vector2 = to_local(dial_point.global_position)
	var gap: float = spot_centre.length()

	draw_arc(spot_centre, _SPOT_RADIUS + 1.0, 0.0, TAU, 24, ink_colour, 2.0, true)

	if gap <= radius - _SPOT_RADIUS:
		return

	var towards_spot: Vector2 = spot_centre / gap
	var tangent_angle: float = acos((radius - _SPOT_RADIUS) / gap)

	for side: float in [1.0, -1.0]:
		var outward: Vector2 = towards_spot.rotated(tangent_angle * side)

		draw_line(spot_centre + outward * _SPOT_RADIUS, outward * radius, ink_colour, 2.0, true)
