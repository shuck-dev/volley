## Draws the soul bound across the court.

class_name SoulBoundOverlay
extends Node2D

## The [color=#ffb33366]orange[/color] of the line marking the soul bound across the court.
const BOUND_LINE_COLOUR := Color(1.0, 0.7, 0.2, 0.4)

var dev_visible: bool = false
var court: Court


func _ready() -> void:
	z_index = 4095
	top_level = true
	visible = false


func _process(_delta: float) -> void:
	if dev_visible:
		queue_redraw()


func _draw() -> void:
	if court == null or court.soul_bound == null:
		return

	var bound_y: float = court.soul_bound.global_position.y
	var left: Vector2 = _project_to_canvas(Vector2(-GameRules.COURT_WIDTH * 0.5, bound_y))
	var right: Vector2 = _project_to_canvas(Vector2(GameRules.COURT_WIDTH * 0.5, bound_y))

	draw_line(left, right, BOUND_LINE_COLOUR, 2.0)


## Shows or hides the overlay, redrawing it when shown.
func set_dev_visible(value: bool) -> void:
	dev_visible = value
	visible = value

	if value:
		queue_redraw()


func _project_to_canvas(world_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * world_pos
