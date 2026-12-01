@tool
extends Node2D

## Where the ground plane's parallel lines meet; the horizon runs through it.
@export var vanishing_point: Vector2 = Vector2(0, -255):
	set(value):
		vanishing_point = value
		queue_redraw()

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
	if Engine.is_editor_hint():
		return

	if not show_in_game or not OS.is_debug_build():
		queue_free()

		return

	z_index = 4095
	z_as_relative = false


func _draw() -> void:
	_draw_horizon()
	_draw_rays()
	_draw_depth_lines()
	draw_line(Vector2(-half_width, ground_y), Vector2(half_width, ground_y), ground_color, 4.0)
	draw_circle(vanishing_point, 12.0, ground_color)


func _draw_horizon() -> void:
	var horizon_y: float = vanishing_point.y
	draw_line(Vector2(-half_width, horizon_y), Vector2(half_width, horizon_y), guide_color, 3.0)


func _draw_rays() -> void:
	var spread: float = _ray_spread()

	for index in ray_count + 1:
		var bottom_x: float = lerpf(-spread, spread, float(index) / ray_count) + vanishing_point.x
		draw_line(vanishing_point, Vector2(bottom_x, bottom_y), guide_color, 2.0)


func _ray_spread() -> float:
	var ground_depth: float = maxf(ground_y - vanishing_point.y, 1.0)
	var bottom_depth: float = bottom_y - vanishing_point.y

	return half_width * bottom_depth / ground_depth


# Spaced as 1/k so equal steps on the ground plane read as equal steps in depth.
func _draw_depth_lines() -> void:
	var span: float = bottom_y - vanishing_point.y

	for k in range(1, depth_line_count + 1):
		var line_y: float = vanishing_point.y + span / k
		draw_line(
			Vector2(-half_width * 2.0, line_y), Vector2(half_width * 2.0, line_y), guide_color, 1.0
		)
