@tool

## A lamp with a star-shaped lens of moulded plastic, raised to a ridge along each point.

class_name StarLamp
extends Control

const POINT_COUNT := 5

## Circles of growing size that overlap, so the glow fades towards its edge.
const GLOW_CIRCLES := 9

## The way towards the daylight that shades the lens.
const DAYLIGHT_DIRECTION := Vector2(-0.6, -0.8)

## Whether the bulb behind the lens is on.
@export var is_lit := false:
	set(new_is_lit):
		is_lit = new_is_lit
		queue_redraw()

@export_group("Lens")
## From the lens's centre to the tip of a point, in pixels.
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

## The width of the dark rim that holds the lens, in pixels.
@export var rim_width := 1.5:
	set(new_width):
		rim_width = new_width
		update_minimum_size()
		queue_redraw()

## How much the daylight brightens and darkens the faces of the unlit lens, from 0 to 1.
@export var unlit_relief := 0.3:
	set(new_relief):
		unlit_relief = new_relief
		queue_redraw()

## How much the daylight brightens and darkens the faces of the lit lens, from 0 to 1.
@export var lit_relief := 0.12:
	set(new_relief):
		lit_relief = new_relief
		queue_redraw()

@export_group("Colours")
## The colour of the plastic around the lens.
@export var rim_colour := Color(0.03, 0.025, 0.02):
	set(new_colour):
		rim_colour = new_colour
		queue_redraw()

## The colour of the lens with the bulb off.
@export var unlit_colour := Color(0.45, 0.25, 0.05):
	set(new_colour):
		unlit_colour = new_colour
		queue_redraw()

## The colour of the lens with the bulb on.
@export var lit_colour := Color(1.0, 0.72, 0.12):
	set(new_colour):
		lit_colour = new_colour
		queue_redraw()

## The colour of the bright middle of the lit lens.
@export var core_colour := Color(1.0, 0.97, 0.75):
	set(new_colour):
		core_colour = new_colour
		queue_redraw()

## The colour of each glow circle, faint because they stack.
@export var glow_colour := Color(1.0, 0.7, 0.15, 0.05):
	set(new_colour):
		glow_colour = new_colour
		queue_redraw()


func _get_minimum_size() -> Vector2:
	return Vector2.ONE * (radius + rim_width) * 2.0


func _draw() -> void:
	draw_set_transform(size * 0.5)

	var outline := _star_outline()

	if is_lit:
		_draw_glow()

	_draw_rim(outline)
	_draw_faces(outline)

	if is_lit:
		draw_circle(Vector2.ZERO, radius * 0.3, core_colour, true, -1.0, true)


func _draw_glow() -> void:
	for circle_index in GLOW_CIRCLES:
		var spread := float(circle_index) / (GLOW_CIRCLES - 1)

		draw_circle(Vector2.ZERO, radius * lerpf(0.8, 1.6, spread), glow_colour, true, -1.0, true)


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


func _draw_faces(outline: PackedVector2Array) -> void:
	var face_colour := lit_colour if is_lit else unlit_colour
	var relief := lit_relief if is_lit else unlit_relief

	for corner_index in outline.size():
		var corner := outline[corner_index]
		var next_corner := outline[(corner_index + 1) % outline.size()]
		var facing := (next_corner - corner).orthogonal().normalized()
		var daylight := facing.dot(DAYLIGHT_DIRECTION) * relief

		var shade := (
			face_colour.lightened(daylight) if daylight > 0.0 else face_colour.darkened(-daylight)
		)

		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, corner, next_corner]), shade)
