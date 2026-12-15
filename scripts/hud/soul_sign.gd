## The soul balance written in light, each changed digit burning out and written afresh.

class_name SoulSign
extends Control

## Where soul motes leave the sign for a bought ball.
@export var mote_spawn: Marker2D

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

## Radius of the light at the pen tip, in pixels.
@export var pen_tip_radius := 5.0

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
var _strokes: Array[PackedVector2Array] = []
var _write_progress: Array[float] = []
var _fading: Array[FadingStroke] = []
var _pulse := 0.0


func _ready() -> void:
	for digit in 10:
		_strokes.append(LightScript.smooth(LightScript.digit_stroke(digit), curve_steps))

	_value = EconomyManager.get_soul_balance()
	_write_progress.resize(str(_value).length())
	_write_progress.fill(1.0)

	EconomyManager.soul_balance_changed.connect(_on_soul_balance_changed)
	update_minimum_size()
	set_process(false)


# Redrawing on every processing frame, the last included, leaves no faded stroke behind.
func _process(delta: float) -> void:
	_advance_writing(delta)
	_age_fading(delta)
	_pulse = move_toward(_pulse, 0.0, delta / pulse_seconds)

	queue_redraw()

	if not _is_animating():
		set_process(false)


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
	var changed := LightScript.changed_digits(_value, balance)

	if str(balance).length() != old_text.length():
		_burn_out_all(old_text)
		_write_progress.resize(str(balance).length())
	else:
		for index in changed:
			_burn_out(int(old_text[index]), index)

	for index in changed:
		_write_progress[index] = 0.0

	_pulse = swell if balance > _value else -gutter
	_value = balance

	update_minimum_size()
	set_process(true)


func _advance_writing(delta: float) -> void:
	for index in _write_progress.size():
		_write_progress[index] = minf(_write_progress[index] + delta / write_seconds, 1.0)


func _age_fading(delta: float) -> void:
	for stroke in _fading:
		stroke.life -= delta / fade_seconds

	_fading.assign(_fading.filter(func(stroke: FadingStroke) -> bool: return stroke.life > 0.0))


func _is_animating() -> bool:
	return not _fading.is_empty() or _pulse != 0.0 or _write_progress.any(_is_unwritten)


func _is_unwritten(progress: float) -> bool:
	return progress < 1.0


func _burn_out_all(old_text: String) -> void:
	for index in old_text.length():
		_burn_out(int(old_text[index]), index)


# Only the part already written burns out, so a digit caught mid-write never flashes whole.
func _burn_out(digit: int, index: int) -> void:
	var stroke := FadingStroke.new()
	stroke.points = LightScript.written_part(_placed_stroke(digit, index), _write_progress[index])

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
	draw_circle(tip, pen_tip_radius, Color(colour, halo_alpha))
	draw_circle(tip, pen_tip_radius * 0.5, Color(colour, halo_alpha))
	draw_circle(tip, core_width, Color.WHITE)
