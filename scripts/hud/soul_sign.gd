## The soul balance written in light, each changed digit burning out and written afresh.

class_name SoulSign
extends Control

## Where soul motes leave the sign for a bought ball.
@export var mote_spawn: Marker2D

## The soft light drawn at the pen tip while a digit is written.
@export var glow_texture: Texture2D

@export_group("Glyph")
## Height of a written digit, in pixels.
@export var glyph_height := 22.0

## Space between digits, in pixels.
@export var digit_gap := 3.0

## Points added between each pair a digit's stroke passes through, so it writes as a curve.
@export_range(1, 16) var curve_steps := 6

@export_group("Stroke")
## Width of the bright core of each stroke, in pixels.
@export var core_width := 2.0

## Width of the coloured halo round each stroke, in pixels.
@export var halo_width := 8.0

## How strongly the halo shows, from none to full.
@export_range(0.0, 1.0) var halo_alpha := 0.4

## How far the core leans from white toward soul's colour.
@export_range(0.0, 1.0) var core_tint := 0.25

@export_group("Writing")
## Seconds to write one digit.
@export var write_seconds := 0.4

## Seconds for a replaced digit to burn out.
@export var fade_seconds := 0.3

## Size of the light at the pen tip, in pixels.
@export var pen_tip_size := 14.0

@export_group("Pulse")
## How much brighter the sign swells as soul comes in.
@export var swell := 0.6

## How far the sign gutters as soul is spent.
@export var gutter := 0.5

## Seconds for a swell or gutter to settle.
@export var pulse_seconds := 0.5


class FadingStroke:
	var points: PackedVector2Array
	var life := 1.0


var _value := 0
var _write_progress: Array[float] = []
var _fading: Array[FadingStroke] = []
var _pulse := 0.0
var _strokes: Array[PackedVector2Array] = []


func _ready() -> void:
	for digit in 10:
		_strokes.append(LightScript.smooth(LightScript.digit_stroke(digit), curve_steps))

	_value = EconomyManager.get_soul_balance()
	_write_progress.resize(str(_value).length())
	_write_progress.fill(1.0)

	EconomyManager.soul_balance_changed.connect(_on_soul_balance_changed)
	update_minimum_size()


func _process(delta: float) -> void:
	var is_animating := false

	for index in _write_progress.size():
		if _write_progress[index] < 1.0:
			_write_progress[index] = minf(_write_progress[index] + delta / write_seconds, 1.0)
			is_animating = true

	for stroke in _fading:
		stroke.life -= delta / fade_seconds

	_fading.assign(_fading.filter(func(stroke: FadingStroke) -> bool: return stroke.life > 0.0))
	_pulse = move_toward(_pulse, 0.0, delta / pulse_seconds)

	if is_animating or not _fading.is_empty() or _pulse != 0.0:
		queue_redraw()


func _get_minimum_size() -> Vector2:
	return Vector2(str(_value).length() * _digit_advance() - digit_gap, glyph_height)


func _draw() -> void:
	var colour: Color = SoulMote.colour_for(_value)
	var brightness := 1.0 + _pulse

	for stroke in _fading:
		_draw_light(stroke.points, colour, stroke.life * brightness)

	var text := str(_value)

	for index in text.length():
		var stroke := _placed_stroke(int(text[index]), index)
		var written := LightScript.written_part(stroke, _write_progress[index])

		_draw_light(written, colour, brightness)

		if _write_progress[index] < 1.0 and not written.is_empty():
			_draw_pen_tip(written[written.size() - 1], colour)


func _on_soul_balance_changed(balance: int) -> void:
	if balance == _value:
		return

	var old_text := str(_value)
	var new_text := str(balance)

	# A change in length shifts every digit along, so the whole number is written afresh.
	if new_text.length() != old_text.length():
		for index in old_text.length():
			_burn_out(int(old_text[index]), index)

		_write_progress.resize(new_text.length())
		_write_progress.fill(0.0)
	else:
		for index in LightScript.changed_digits(_value, balance):
			_burn_out(int(old_text[index]), index)
			_write_progress[index] = 0.0

	_pulse = swell if balance > _value else -gutter
	_value = balance

	update_minimum_size()
	queue_redraw()


func _burn_out(digit: int, index: int) -> void:
	var stroke := FadingStroke.new()
	stroke.points = _placed_stroke(digit, index)

	_fading.append(stroke)


func _placed_stroke(digit: int, index: int) -> PackedVector2Array:
	var glyph_scale := glyph_height / LightScript.GLYPH_BOX.y
	var offset := Vector2(index * _digit_advance(), 0.0)
	var placed := PackedVector2Array()

	for point in _strokes[digit]:
		placed.append(point * glyph_scale + offset)

	return placed


func _digit_advance() -> float:
	return LightScript.GLYPH_BOX.x * glyph_height / LightScript.GLYPH_BOX.y + digit_gap


func _draw_light(points: PackedVector2Array, colour: Color, strength: float) -> void:
	if points.size() < 2:
		return

	var halo := Color(colour, halo_alpha * strength)
	var core := Color(Color.WHITE.lerp(colour, core_tint), strength)

	draw_polyline(points, halo, halo_width, true)
	draw_polyline(points, core, core_width, true)


func _draw_pen_tip(tip: Vector2, colour: Color) -> void:
	var tip_size := Vector2.ONE * pen_tip_size

	draw_texture_rect(glow_texture, Rect2(tip - tip_size * 0.5, tip_size), false, colour)
