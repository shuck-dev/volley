@tool

## A row of pixel-art seven-segment digits that shows a whole number, with unlit segments faintly visible.
## Each glyph pixel is drawn as a whole number of real screen pixels, so the digits stay crisp at any window size.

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

## The size of one digit's pixel glyph.
const GLYPH_SIZE := Vector2i(13, 23)

## How far a screen scale may sit above a whole number and still count as it.
const SCALE_TOLERANCE := 0.01

## How far the dark backing reaches past the digits.
const BACKING_MARGIN := 2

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

## The whole-pixel space between digits.
@export var digit_gap: int = 3:
	set(new_gap):
		digit_gap = new_gap
		update_minimum_size()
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

var _segment_pixels: Array[Array] = _build_segment_pixels()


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


## How many real screen pixels one glyph pixel takes at a screen scale of `screen_scale`.
## Rounds up, so the digits never draw smaller than their design size.
static func pixels_per_glyph_pixel(screen_scale: float) -> int:
	# The tolerance keeps float noise on an exact scale from adding a whole extra pixel.
	return maxi(1, ceili(screen_scale - SCALE_TOLERANCE))


func _enter_tree() -> void:
	get_viewport().size_changed.connect(_on_screen_scale_changed)


func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_on_screen_scale_changed)


func _get_minimum_size() -> Vector2:
	return Vector2(_glyph_row_size()) * pixels_per_glyph_pixel(_screen_scale()) / _screen_scale()


# Pixel art reads only on whole pixels, so the drawing runs in real screen pixels.
# It starts from a corner snapped to the screen grid, and each glyph pixel is a whole number of screen pixels wide.
func _draw() -> void:
	var to_screen := _to_screen()
	var screen_scale := _screen_scale()
	var glyph_pixel := pixels_per_glyph_pixel(screen_scale)
	var spare := size * screen_scale - Vector2(_glyph_row_size() * glyph_pixel)
	var corner := (to_screen.origin + spare * 0.5).round()

	draw_set_transform_matrix(
		to_screen.affine_inverse() * Transform2D(0.0, Vector2.ONE * glyph_pixel, 0.0, corner)
	)
	draw_rect(Rect2(Vector2.ZERO, _glyph_row_size()).grow(BACKING_MARGIN), backing_colour)

	var lit := segments_for(value, digit_count)

	for index in digit_count:
		var origin := Vector2i(index * (GLYPH_SIZE.x + digit_gap), 0)

		for segment in 7:
			var is_lit: bool = (lit[index] & (1 << segment)) != 0
			var colour := lit_colour if is_lit else unlit_colour

			for run: Rect2i in _segment_pixels[segment]:
				draw_rect(Rect2(run.position + origin, run.size), colour)


func _glyph_row_size() -> Vector2i:
	return Vector2i(digit_count * GLYPH_SIZE.x + (digit_count - 1) * digit_gap, GLYPH_SIZE.y)


# From this control's space to the window's real pixels, through the canvas, the camera and the stretch.
func _to_screen() -> Transform2D:
	if not is_inside_tree():
		return Transform2D.IDENTITY

	return get_viewport().get_final_transform() * get_global_transform_with_canvas()


func _screen_scale() -> float:
	return maxf(_to_screen().get_scale().x, 0.01)


func _on_screen_scale_changed() -> void:
	update_minimum_size()
	queue_redraw()


# Each segment is three pixels thick with its outer lines a pixel shorter at each end.
# Neighbouring segments then meet with a one-pixel diagonal gap.
static func _build_segment_pixels() -> Array[Array]:
	var middle := (GLYPH_SIZE.y - 3) / 2
	var right := GLYPH_SIZE.x - 3

	return [
		_horizontal(0),
		_vertical(right, 3, middle - 3),
		_vertical(right, middle + 3, middle - 3),
		_horizontal(GLYPH_SIZE.y - 3),
		_vertical(0, middle + 3, middle - 3),
		_vertical(0, 3, middle - 3),
		_horizontal(middle),
	]


static func _horizontal(top: int) -> Array[Rect2i]:
	return [
		Rect2i(3, top, GLYPH_SIZE.x - 6, 1),
		Rect2i(2, top + 1, GLYPH_SIZE.x - 4, 1),
		Rect2i(3, top + 2, GLYPH_SIZE.x - 6, 1),
	]


static func _vertical(left: int, top: int, length: int) -> Array[Rect2i]:
	return [
		Rect2i(left + 1, top, 1, length),
		Rect2i(left, top + 1, 1, length - 2),
		Rect2i(left + 2, top + 1, 1, length - 2),
	]
