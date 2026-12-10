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

## The highest number marked on the gauge.
@export var highest_mark: int = 5:
	set(value):
		highest_mark = value
		queue_redraw()

## The words under the needle's pivot.
@export var caption: String = "IN PLAY"

@export_group("Look")
## The gauge's radius in pixels.
@export var radius: float = 38.0

## The gauge's face.
@export var face_colour: Color = Color(0.94, 0.89, 0.78)

## The rim, ticks, numerals and caption.
@export var ink_colour: Color = Color(0.16, 0.18, 0.23)

## The needle.
@export var needle_colour: Color = Color(0.69, 0.23, 0.18)

## The number the needle points at.
var reading: int = 1:
	set(value):
		reading = value
		queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, face_colour, true, -1.0, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, ink_colour, 2.0, true)
	_draw_needle()
	_draw_marks()
	_draw_caption()


## How far `value` sits along a sweep marked 1 to `highest`, from 0 at the first mark to 1 at the last.
static func sweep_weight(value: int, highest: int) -> float:
	return clampf(float(value - 1) / float(maxi(highest - 1, 1)), 0.0, 1.0)


static func _needle_angle(value: int, highest: int) -> float:
	return lerpf(_SWEEP_START, _SWEEP_END, sweep_weight(value, highest))


func _draw_marks() -> void:
	for mark in range(1, highest_mark + 1):
		var direction := Vector2.from_angle(_needle_angle(mark, highest_mark))

		draw_line(
			direction * radius * _TICK_INNER_RATIO,
			direction * radius * _TICK_OUTER_RATIO,
			ink_colour,
			2.0,
			true
		)

		_draw_centred_text(str(mark), direction * radius * _NUMERAL_RATIO, 0.3, _NUMERAL_FONT_SIZE)


func _draw_needle() -> void:
	var tip := Vector2.from_angle(_needle_angle(reading, highest_mark)) * radius * _NEEDLE_RATIO

	draw_line(Vector2.ZERO, tip, needle_colour, 3.0, true)
	draw_circle(Vector2.ZERO, 3.0, ink_colour, true, -1.0, true)


func _draw_caption() -> void:
	_draw_centred_text(caption, Vector2.ZERO, 1.4, _CAPTION_FONT_SIZE)


# The baseline sits `drop` text heights below `anchor`, so text centres across it and hangs below.
func _draw_centred_text(text: String, anchor: Vector2, drop: float, font_size: int) -> void:
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)

	draw_string(
		font,
		anchor + Vector2(-text_size.x * 0.5, text_size.y * drop),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		ink_colour
	)
