## A read-only gauge whose needle points at a number marked across its top.

class_name DialGauge
extends Node2D

const _SWEEP_START: float = PI * 1.1
const _SWEEP_END: float = PI * 1.9
const _TICK_INNER_RATIO: float = 0.78
const _TICK_OUTER_RATIO: float = 0.95
const _NUMERAL_RATIO: float = 0.58
const _NEEDLE_RATIO: float = 0.75
const _NUMERAL_FONT_SIZE: int = 11
const _CAPTION_FONT_SIZE: int = 10

## The gauge's radius in pixels.
@export var radius: float = 38.0

## The highest number marked on the gauge.
@export var highest_mark: int = 5

## The words under the needle's pivot.
@export var caption: String = "IN PLAY"

## The ticks, numerals and caption.
@export var ink_colour: Color = Color(0.16, 0.18, 0.23)

## The needle.
@export var needle_colour: Color = Color(0.69, 0.23, 0.18)

## The number the needle points at.
var reading: int = 1:
	set(value):
		reading = value
		queue_redraw()


func _draw() -> void:
	_draw_needle()
	_draw_marks()
	_draw_caption()


## The needle's angle for a reading, sweeping left to right across the top of the gauge.
static func needle_angle(value: int, highest: int) -> float:
	var weight: float = clampf(float(value - 1) / float(maxi(highest - 1, 1)), 0.0, 1.0)

	return lerpf(_SWEEP_START, _SWEEP_END, weight)


func _draw_marks() -> void:
	var font: Font = ThemeDB.fallback_font

	for mark in range(1, highest_mark + 1):
		var direction := Vector2.from_angle(needle_angle(mark, highest_mark))

		draw_line(
			direction * radius * _TICK_INNER_RATIO,
			direction * radius * _TICK_OUTER_RATIO,
			ink_colour,
			2.0
		)

		var numeral := str(mark)
		var numeral_size: Vector2 = font.get_string_size(
			numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, _NUMERAL_FONT_SIZE
		)
		var centre: Vector2 = direction * radius * _NUMERAL_RATIO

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
	var tip := Vector2.from_angle(needle_angle(reading, highest_mark)) * radius * _NEEDLE_RATIO

	draw_line(Vector2.ZERO, tip, needle_colour, 3.0)
	draw_circle(Vector2.ZERO, 3.0, ink_colour)


func _draw_caption() -> void:
	var font: Font = ThemeDB.fallback_font
	var caption_size: Vector2 = font.get_string_size(
		caption, HORIZONTAL_ALIGNMENT_LEFT, -1, _CAPTION_FONT_SIZE
	)

	draw_string(
		font,
		Vector2(-caption_size.x * 0.5, caption_size.y * 1.4),
		caption,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		_CAPTION_FONT_SIZE,
		ink_colour
	)
