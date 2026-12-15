## A row of dots, one per level, filled for each level owned.

class_name UpgradePips
extends Control

## Distance between one dot and the next, closing up when a long row would pass the width.
@export var spacing := 9.0
@export var radius := 2.6
@export var outline_width := 1.4

var _level := 0
var _max_level := 0
var _colour := Color.WHITE


func _draw() -> void:
	var gap_count := maxi(_max_level - 1, 1)
	var fitted_spacing := minf(spacing, (size.x - radius * 2.0) / gap_count)
	var first_x := (size.x - (_max_level - 1) * fitted_spacing) / 2.0
	var centre_y := size.y / 2.0

	for index in _max_level:
		var dot_centre := Vector2(first_x + index * fitted_spacing, centre_y)

		if index < _level:
			draw_circle(dot_centre, radius, _colour, true, -1.0, true)
		else:
			draw_circle(dot_centre, radius, _colour, false, outline_width, true)


func show_levels(level: int, max_level: int, colour: Color) -> void:
	_level = level
	_max_level = max_level
	_colour = colour

	queue_redraw()
