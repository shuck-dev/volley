@tool

## A star-shaped LED of moulded plastic that lights in one colour.

class_name StarLamp
extends Control

const POINT_COUNT := 5

## Whether the LED is on.
@export var is_lit := false:
	set(new_is_lit):
		is_lit = new_is_lit
		queue_redraw()

@export_group("Shape")
## From the star's centre to the tip of a point, in pixels.
@export var radius := 10.5:
	set(new_radius):
		radius = new_radius
		update_minimum_size()
		queue_redraw()

## How far out the notches between points sit, as a fraction of the radius.
@export var notch_reach := 0.52:
	set(new_reach):
		notch_reach = new_reach
		queue_redraw()

## The width of the dark rim that holds the star, in pixels.
@export var rim_width := 1.5:
	set(new_width):
		rim_width = new_width
		update_minimum_size()
		queue_redraw()

@export_group("Colours")
## The colour of the rim around the star.
@export var rim_colour := Color(0.03, 0.025, 0.02):
	set(new_colour):
		rim_colour = new_colour
		queue_redraw()

## The colour of the star with the LED off.
@export var unlit_colour := Color(0.3, 0.07, 0.05):
	set(new_colour):
		unlit_colour = new_colour
		queue_redraw()

## The colour of the star with the LED on.
@export var lit_colour := Color(1.0, 0.16, 0.1):
	set(new_colour):
		lit_colour = new_colour
		queue_redraw()


func _get_minimum_size() -> Vector2:
	return Vector2.ONE * (radius + rim_width) * 2.0


func _draw() -> void:
	draw_set_transform(size * 0.5)

	var outline := _star_outline()

	_draw_rim(outline)
	draw_colored_polygon(outline, lit_colour if is_lit else unlit_colour)


# Tips and notches in turn, clockwise from the top.
func _star_outline() -> PackedVector2Array:
	var outline := PackedVector2Array()

	for corner_index in POINT_COUNT * 2:
		var reach := radius if corner_index % 2 == 0 else radius * notch_reach

		outline.append(Vector2.UP.rotated(corner_index * PI / POINT_COUNT) * reach)

	return outline


func _draw_rim(outline: PackedVector2Array) -> void:
	for corner_index in outline.size():
		var corner := outline[corner_index]
		var next_corner := outline[(corner_index + 1) % outline.size()]

		draw_line(corner, next_corner, rim_colour, rim_width * 2.0, true)
		draw_circle(corner, rim_width, rim_colour, true, -1.0, true)
