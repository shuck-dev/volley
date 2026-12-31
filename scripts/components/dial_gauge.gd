## A needle gauge the player can only read, marked evenly from zero.

class_name DialGauge
extends Node2D

## Emitted when a new reading or new marks move the needle.
signal needle_moved

const _SWEEP_START: float = PI * 0.8
const _SWEEP_END: float = PI * 2.2

@export_group("Face")
## The gauge's radius in pixels.
@export var radius: float = 38.0

## The colour of the face.
@export var face_colour: Color = Color(0.94, 0.89, 0.78)

## The colour of the rim, ticks, numerals and caption.
@export var ink_colour: Color = Color(0.16, 0.18, 0.23)

@export_group("Ticks")
## The gap between unnumbered ticks.
@export var minor_step: int = 5:
	set(value):
		minor_step = value
		queue_redraw()

## Where a numbered tick starts, as a fraction of the radius.
@export var tick_inner_ratio: float = 0.78

## Where an unnumbered tick starts, as a fraction of the radius.
@export var minor_tick_inner_ratio: float = 0.87

## Where every tick ends, as a fraction of the radius.
@export var tick_outer_ratio: float = 0.95

@export_group("Numerals")
## How far out the numerals sit, as a fraction of the radius.
@export var numeral_ratio: float = 0.58

## The numerals' font size.
@export var numeral_font_size: int = 14

@export_group("Needle")
## The reading needle's length, as a fraction of the radius.
@export var needle_ratio: float = 0.75

## The colour of the reading needle.
@export var needle_colour: Color = Color(0.69, 0.23, 0.18)

@export_group("Caption")
## The words in the gap at the foot of the gauge.
@export var caption: String = ""

## How far below the centre the caption sits, as a fraction of the radius.
@export var caption_ratio: float = 0.62

## The caption's font size.
@export var caption_font_size: int = 10

## The values marked with a number and a long tick, evenly spaced along the sweep.
var numbered_marks: Array[float] = []:
	set(value):
		numbered_marks = value.duplicate()
		numbered_marks.sort()
		queue_redraw()

		needle_moved.emit()

## The value the reading needle points at.
var reading: float = 0.0:
	set(value):
		reading = value
		queue_redraw()

		needle_moved.emit()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, face_colour, true, -1.0, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, ink_colour, 2.0, true)
	_draw_marks()
	_draw_needle(reading, needle_ratio, needle_colour, 3.0)
	draw_circle(Vector2.ZERO, 3.0, ink_colour, true, -1.0, true)
	_draw_caption()


## The next reading towards [param target], falling at once and climbing at most [param max_rise].
static func next_reading(current: float, target: float, max_rise: float) -> float:
	return target if target <= current else minf(current + max_rise, target)


## Which way the reading needle points from the centre, as a unit vector.
func needle_direction() -> Vector2:
	return _direction_of(reading)


## How far along a sweep from [param lowest] to [param highest] a value sits, from 0 to 1.
static func sweep_weight(value: float, lowest: float, highest: float) -> float:
	return clampf((value - lowest) / maxf(highest - lowest, 1.0), 0.0, 1.0)


## How far along the sweep a value sits, from 0 to 1, with zero and ascending marks evenly spaced.
static func scale_weight(value: float, marks: Array[float]) -> float:
	var lower: float = 0.0

	for index in marks.size():
		var upper: float = marks[index]

		if value <= upper:
			var within: float = (maxf(value, lower) - lower) / maxf(upper - lower, 0.001)

			return (index + within) / marks.size()

		lower = upper

	return 1.0


## The angle a needle points at for a weight along the sweep, from 0 to 1.
static func sweep_angle(weight: float) -> float:
	return lerpf(_SWEEP_START, _SWEEP_END, weight)


func _direction_of(value: float) -> Vector2:
	return Vector2.from_angle(sweep_angle(scale_weight(value, numbered_marks)))


func _draw_marks() -> void:
	_draw_tick(_direction_of(0.0), tick_inner_ratio, 2.0)

	if numbered_marks.is_empty():
		return

	var top_mark: float = numbered_marks[numbered_marks.size() - 1]

	for mark in range(minor_step, ceili(top_mark), maxi(minor_step, 1)):
		if not numbered_marks.has(float(mark)):
			_draw_tick(_direction_of(mark), minor_tick_inner_ratio, 1.0)

	for mark in numbered_marks:
		var direction: Vector2 = _direction_of(mark)
		var numeral: String = String.num(mark).trim_suffix(".0")

		_draw_tick(direction, tick_inner_ratio, 2.0)
		_draw_centred_text(numeral, direction * radius * numeral_ratio, 0.3, numeral_font_size)


func _draw_tick(direction: Vector2, inner_ratio: float, width: float) -> void:
	draw_line(
		direction * radius * inner_ratio,
		direction * radius * tick_outer_ratio,
		ink_colour,
		width,
		true
	)


func _draw_needle(value: float, length_ratio: float, colour: Color, width: float) -> void:
	var tip: Vector2 = _direction_of(value) * radius * length_ratio

	draw_line(Vector2.ZERO, tip, colour, width, true)


func _draw_caption() -> void:
	_draw_centred_text(caption, Vector2.DOWN * radius * caption_ratio, 0.3, caption_font_size)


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
