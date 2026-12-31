## Shows how many of an upgrade's levels are owned, one dot each.

class_name UpgradePips
extends Control

## The distance between dot centres, in pixels.
@export var dot_spacing := 9.0

## Dot radius in pixels.
@export var radius := 2.6

## Outline width of an unfilled dot, in pixels.
@export var outline_width := 1.4

var _level := 0
var _max_level := 0
var _colour := Color.WHITE


func _draw() -> void:
	var first_x := (size.x - (_max_level - 1) * dot_spacing) / 2.0
	var centre_y := size.y / 2.0

	for index in _max_level:
		var dot_centre := Vector2(first_x + index * dot_spacing, centre_y)

		if index < _level:
			draw_circle(dot_centre, radius, _colour, true, -1.0, true)
		else:
			draw_circle(dot_centre, radius, _colour, false, outline_width, true)


## Draws a dot per level to [param max_level], the first [param level] filled, in [param colour].
func show_levels(level: int, max_level: int, colour: Color) -> void:
	_level = level
	_max_level = max_level
	_colour = colour

	queue_redraw()
