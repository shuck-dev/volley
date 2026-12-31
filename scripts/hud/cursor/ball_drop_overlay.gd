## A dev ring at the cursor showing whether a drop is allowed.

class_name BallDropOverlay
extends Node2D

const DEFAULT_STYLE: CursorStyle = preload("res://resources/hud/cursor_style.tres")

static var instance: BallDropOverlay

## Colour-per-state plus ring metrics.
@export var style: CursorStyle = DEFAULT_STYLE

var dev_visible: bool = false
var _state: CursorState.State = CursorState.State.DEFAULT


func _ready() -> void:
	instance = self

	if style == null:
		style = DEFAULT_STYLE

	z_index = 4096
	visible = false


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _draw() -> void:
	if _state == CursorState.State.DEFAULT:
		return

	var ring_colour: Color = _colour_for_state(_state)

	draw_arc(
		Vector2.ZERO, style.cursor_radius_px, 0.0, TAU, 32, ring_colour, style.ring_width_px, true
	)

	draw_circle(Vector2.ZERO, style.ring_width_px, ring_colour)


## Moves the ring to the screen point of a world position and redraws it when the state changes.
func set_state(state: CursorState.State, world_position: Vector2) -> void:
	global_position = get_viewport().get_canvas_transform() * world_position

	if state == _state:
		return

	_state = state
	visible = dev_visible and state != CursorState.State.DEFAULT
	queue_redraw()


## Forwards to the live overlay, doing nothing when the scene has none.
static func update_state(state: CursorState.State, world_position: Vector2) -> void:
	if is_instance_valid(instance):
		instance.set_state(state, world_position)


func _colour_for_state(state: CursorState.State) -> Color:
	match state:
		CursorState.State.CAN_DROP:
			return style.colour_can_drop

		CursorState.State.FORBIDDEN:
			return style.colour_forbidden

		_:
			return style.colour_default
