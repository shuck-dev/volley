## A textbook-style magnified circle that zooms in on a small dial, its needle on the current reading.

class_name DialInset
extends Node2D

const _SWEEP_START: float = PI
const _SWEEP_END: float = TAU
const _SMALL_DIAL_RADIUS: float = 3.6
const _NUMERAL_FONT_SIZE: int = 14
const _CAPTION_FONT_SIZE: int = 10

## The small dial this inset magnifies, in the parent's space.
@export var dial_point: Marker2D

## The inset circle's radius in pixels.
@export var radius: float = 46.0

## The highest number marked on the gauge.
@export var highest_mark: int = 5

## The words under the gauge.
@export var caption: String = "IN PLAY"

## The gauge face.
@export var face_colour: Color = Color(0.94, 0.89, 0.78)

## The rim, ticks, numerals and leader lines.
@export var ink_colour: Color = Color(0.16, 0.18, 0.23)

## The needle.
@export var needle_colour: Color = Color(0.69, 0.23, 0.18)

## The number the needle points at.
var reading: int = 1:
	set(value):
		reading = value
		queue_redraw()


func _draw() -> void:
	_draw_leader_lines()
	draw_circle(Vector2.ZERO, radius, face_colour)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, ink_colour, 1.5)
	_draw_needle()
	_draw_marks()
	_draw_caption()


## The needle's angle for a reading, sweeping left to right across the top of the gauge.
static func needle_angle(value: int, highest: int) -> float:
	var weight: float = clampf(float(value - 1) / float(maxi(highest - 1, 1)), 0.0, 1.0)

	return lerpf(_SWEEP_START, _SWEEP_END, weight)


func _draw_leader_lines() -> void:
	var small_centre: Vector2 = to_local(dial_point.global_position)
	var across: Vector2 = small_centre.direction_to(Vector2.ZERO).orthogonal()

	for side: float in [1.0, -1.0]:
		draw_line(
			small_centre + across * _SMALL_DIAL_RADIUS * side,
			across * radius * side,
			ink_colour,
			1.0
		)

	draw_arc(small_centre, _SMALL_DIAL_RADIUS + 1.0, 0.0, TAU, 16, ink_colour, 1.0)


func _draw_marks() -> void:
	var font: Font = ThemeDB.fallback_font

	for mark in range(1, highest_mark + 1):
		var direction := Vector2.from_angle(needle_angle(mark, highest_mark))

		draw_line(direction * radius * 0.78, direction * radius * 0.9, ink_colour, 1.0)

		var numeral := str(mark)
		var numeral_size: Vector2 = font.get_string_size(
			numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, _NUMERAL_FONT_SIZE
		)
		var centre: Vector2 = direction * radius * 0.6

		draw_string(
			font,
			centre + Vector2(-numeral_size.x * 0.5, numeral_size.y * 0.3),
			numeral,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			_NUMERAL_FONT_SIZE,
			ink_colour
		)


func _draw_needle() -> void:
	var tip := Vector2.from_angle(needle_angle(reading, highest_mark)) * radius * 0.72

	draw_line(Vector2.ZERO, tip, needle_colour, 1.5)
	draw_circle(Vector2.ZERO, 2.0, ink_colour)


func _draw_caption() -> void:
	var font: Font = ThemeDB.fallback_font
	var caption_size: Vector2 = font.get_string_size(
		caption, HORIZONTAL_ALIGNMENT_LEFT, -1, _CAPTION_FONT_SIZE
	)

	draw_string(
		font,
		Vector2(-caption_size.x * 0.5, radius * 0.5),
		caption,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		_CAPTION_FONT_SIZE,
		ink_colour
	)
