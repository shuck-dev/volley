@tool
extends Node2D

## Drag this node to place the vanishing point; the horizon runs through it.

## The line the players stand on, drawn in its own colour as the scale reference.
@export var ground_y: float = 390.0:
	set(value):
		ground_y = value
		queue_redraw()

@export var half_width: float = 1920.0:
	set(value):
		half_width = value
		queue_redraw()

@export var bottom_y: float = 1100.0:
	set(value):
		bottom_y = value
		queue_redraw()

@export_range(2, 64) var ray_count: int = 24:
	set(value):
		ray_count = value
		queue_redraw()

@export_range(1, 32) var depth_line_count: int = 10:
	set(value):
		depth_line_count = value
		queue_redraw()

@export var show_in_game: bool = true
@export var guide_color: Color = Color(0.0, 1.0, 1.0, 0.5)
@export var ground_color: Color = Color(1.0, 0.3, 0.3, 0.8)


func _ready() -> void:
	set_notify_transform(true)

	if Engine.is_editor_hint():
		return

	if not show_in_game or not OS.is_debug_build():
		queue_free()

		return

	z_index = 4095
	z_as_relative = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()


func _draw() -> void:
	var left: float = -half_width - global_position.x
	var right: float = half_width - global_position.x
	var ground: float = ground_y - global_position.y
	var bottom: float = bottom_y - global_position.y

	draw_line(Vector2(left, 0), Vector2(right, 0), guide_color, 3.0)
	_draw_rays(ground, bottom)
	_draw_depth_lines(left, right, bottom)
	draw_line(Vector2(left, ground), Vector2(right, ground), ground_color, 4.0)
	draw_circle(Vector2.ZERO, 12.0, ground_color)


func _draw_rays(ground: float, bottom: float) -> void:
	var spread: float = half_width * bottom / maxf(ground, 1.0)

	for index in ray_count + 1:
		var bottom_x: float = lerpf(-spread, spread, float(index) / ray_count)
		draw_line(Vector2.ZERO, Vector2(bottom_x, bottom), guide_color, 2.0)


# Spaced as 1/k so equal steps on the ground plane read as equal steps in depth.
func _draw_depth_lines(left: float, right: float, bottom: float) -> void:
	for k in range(1, depth_line_count + 1):
		var line_y: float = bottom / k
		draw_line(Vector2(left, line_y), Vector2(right, line_y), guide_color, 1.0)
