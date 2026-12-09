@tool

## A row of seven-segment digits that shows a whole number, with unlit segments left faintly visible.

class_name SegmentDisplay
extends Control

## Lit segments for each digit, one bit per segment.
## The bits run top, upper right, lower right, bottom, lower left, upper left, middle.
const DIGIT_SEGMENTS: Array[int] = [
	0b0111111,
	0b0000110,
	0b1011011,
	0b1001111,
	0b1100110,
	0b1101101,
	0b1111101,
	0b0000111,
	0b1111111,
	0b1101111,
]

## How far the dark backing reaches past the digits.
const BACKING_MARGIN := 3.0

## The number shown, capped at the largest the digits can hold.
@export var value: int = 0:
	set(new_value):
		value = new_value
		queue_redraw()

## How many digits the display holds.
@export_range(1, 8) var digit_count: int = 4:
	set(new_count):
		digit_count = clampi(new_count, 1, 8)
		update_minimum_size()
		queue_redraw()

## The size of one digit.
@export var digit_size := Vector2(16, 28):
	set(new_size):
		digit_size = new_size
		update_minimum_size()
		queue_redraw()

## The space between digits.
@export var digit_gap: float = 5.0:
	set(new_gap):
		digit_gap = new_gap
		update_minimum_size()
		queue_redraw()

## The thickness of each segment.
@export var segment_thickness: float = 4.0:
	set(new_thickness):
		segment_thickness = new_thickness
		queue_redraw()

## The colour of a lit segment.
@export var lit_colour := Color(1.0, 0.16, 0.1):
	set(new_colour):
		lit_colour = new_colour
		queue_redraw()

## The colour of the panel behind the digits.
@export var backing_colour := Color(0.04, 0.03, 0.03):
	set(new_colour):
		backing_colour = new_colour
		queue_redraw()

## The colour of an unlit segment.
@export var unlit_colour := Color(1.0, 0.16, 0.1, 0.1):
	set(new_colour):
		unlit_colour = new_colour
		queue_redraw()


## The segment bits to light for each digit, left to right, with leading digits left dark.
static func segments_for(number: int, digits: int) -> Array[int]:
	var largest := int(pow(10, digits)) - 1
	var shown := clampi(number, 0, largest)
	var text := str(shown)
	var segments: Array[int] = []

	for index in digits:
		var text_index := index - (digits - text.length())
		segments.append(0 if text_index < 0 else DIGIT_SEGMENTS[int(text[text_index])])

	return segments


func _get_minimum_size() -> Vector2:
	return Vector2(digit_count * digit_size.x + (digit_count - 1) * digit_gap, digit_size.y)


func _draw() -> void:
	var lit := segments_for(value, digit_count)

	draw_rect(Rect2(Vector2.ZERO, size).grow(BACKING_MARGIN), backing_colour)

	for index in digit_count:
		var origin := Vector2(index * (digit_size.x + digit_gap), 0)

		for segment in 7:
			var is_lit: bool = (lit[index] & (1 << segment)) != 0
			var colour := lit_colour if is_lit else unlit_colour

			draw_colored_polygon(_segment_shape(origin, segment), colour)


func _segment_shape(origin: Vector2, segment: int) -> PackedVector2Array:
	var width := digit_size.x
	var height := digit_size.y
	var half := segment_thickness * 0.5
	var starts: Array[Vector2] = [
		Vector2(0, half),
		Vector2(width - half, 0),
		Vector2(width - half, height * 0.5),
		Vector2(0, height - half),
		Vector2(half, height * 0.5),
		Vector2(half, 0),
		Vector2(0, height * 0.5),
	]
	var is_horizontal := segment == 0 or segment == 3 or segment == 6
	var length := width if is_horizontal else height * 0.5

	return _bar(origin + starts[segment], length, is_horizontal)


# A pointed bar from start along one axis, inset so neighbouring segments leave a hairline gap.
func _bar(start: Vector2, length: float, is_horizontal: bool) -> PackedVector2Array:
	var half := segment_thickness * 0.5
	var inset := 1.0
	var along := Vector2.RIGHT if is_horizontal else Vector2.DOWN
	var across := Vector2.DOWN if is_horizontal else Vector2.RIGHT
	var head := start + along * inset
	var tail := start + along * (length - inset)

	return PackedVector2Array(
		[
			head,
			head + along * half - across * half,
			tail - along * half - across * half,
			tail,
			tail - along * half + across * half,
			head + along * half + across * half,
		]
	)
