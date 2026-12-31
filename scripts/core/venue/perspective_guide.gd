@tool
class_name PerspectiveGuide
extends Node2D

## The perspective lines a venue is drawn along, for placing its art.
## Drag this node to place the vanishing point, or its dot in game.

const GRAB_RADIUS: float = 32.0

@export_group("Horizon")
## When on, dragging only slides the vanishing point along the horizon at [member horizon_y].
@export var lock_horizon: bool = true:
	set(value):
		lock_horizon = value
		_snap_to_horizon()

## The global y the guide snaps to while [member lock_horizon] is on.
@export var horizon_y: float = -170.0:
	set(value):
		horizon_y = value
		_snap_to_horizon()

@export_group("Ground")
## The line the players stand on, drawn in its own colour as the scale reference.
@export var ground_y: float = 390.0:
	set(value):
		ground_y = value
		queue_redraw()

## Colour of the ground line and the vanishing point dot.
@export var ground_colour: Color = Color(1.0, 0.3, 0.3, 0.8)

@export_group("Bounds")
## Pixels the guide reaches left and right of the world origin.
@export var half_width: float = 1920.0:
	set(value):
		half_width = value
		queue_redraw()

## The guide's top edge, as a global y in pixels.
@export var top_y: float = -1400.0:
	set(value):
		top_y = value
		queue_redraw()

## The guide's bottom edge, as a global y in pixels.
@export var bottom_y: float = 1100.0:
	set(value):
		bottom_y = value
		queue_redraw()

@export_group("Lines")
## Rays drawn around the vanishing point.
@export_range(4, 180) var ray_count: int = 72:
	set(value):
		ray_count = value
		queue_redraw()

## Depth lines drawn below the horizon.
@export_range(1, 32) var depth_line_count: int = 10:
	set(value):
		depth_line_count = value
		queue_redraw()

## Colour of the horizon, rays and depth lines.
@export var guide_colour: Color = Color(0.0, 1.0, 1.0, 0.5)

var _dragging: bool = false


func _ready() -> void:
	set_notify_transform(true)
	_snap_to_horizon()

	if Engine.is_editor_hint():
		return

	if not OS.is_debug_build():
		queue_free()

		return

	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return

	var mouse_button := event as InputEventMouseButton
	var mouse_motion := event as InputEventMouseMotion

	if mouse_button != null and mouse_button.button_index == MOUSE_BUTTON_LEFT:
		var was_dragging: bool = _dragging

		_dragging = (
			mouse_button.pressed
			and get_global_mouse_position().distance_to(global_position) <= GRAB_RADIUS
		)

		if _dragging or was_dragging:
			get_viewport().set_input_as_handled()
	elif mouse_motion != null and _dragging:
		global_position = get_global_mouse_position()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_snap_to_horizon()
		queue_redraw()


func _draw() -> void:
	var bounds := Rect2(
		Vector2(-half_width, top_y) - global_position, Vector2(half_width * 2.0, bottom_y - top_y)
	)

	var local_ground_y: float = ground_y - global_position.y

	draw_line(Vector2(bounds.position.x, 0), Vector2(bounds.end.x, 0), guide_colour, 3.0)
	_draw_rays(bounds)
	_draw_depth_lines(bounds)

	draw_line(
		Vector2(bounds.position.x, local_ground_y),
		Vector2(bounds.end.x, local_ground_y),
		ground_colour,
		4.0
	)

	draw_circle(Vector2.ZERO, 12.0, ground_colour)


## Shows or hides the guide.
func set_dev_visible(value: bool) -> void:
	visible = value


func _snap_to_horizon() -> void:
	if lock_horizon and is_inside_tree() and not is_equal_approx(global_position.y, horizon_y):
		global_position.y = horizon_y


func _draw_rays(bounds: Rect2) -> void:
	for index in ray_count:
		var direction := Vector2.RIGHT.rotated(TAU * index / ray_count)

		var reach: float = minf(
			_axis_reach(direction.x, bounds.position.x, bounds.end.x),
			_axis_reach(direction.y, bounds.position.y, bounds.end.y)
		)

		draw_line(Vector2.ZERO, direction * maxf(reach, 0.0), guide_colour, 2.0)


func _axis_reach(component: float, low: float, high: float) -> float:
	if component > 0.0:
		return high / component

	if component < 0.0:
		return low / component

	return INF


# Spaced as 1/depth_index so equal steps on the ground plane read as equal steps in depth.
func _draw_depth_lines(bounds: Rect2) -> void:
	for depth_index in range(1, depth_line_count + 1):
		var line_y: float = bounds.end.y / depth_index

		draw_line(
			Vector2(bounds.position.x, line_y), Vector2(bounds.end.x, line_y), guide_colour, 1.0
		)
