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
## Width of a stroke's bright core, in pixels, before the glow spreads round it.
@export var core_width := 2.0

## Room left round the digits for the glow to spread into, in pixels.
@export var glow_room := 8.0

## How many times finer than the sign the strokes are drawn, so their edges stay smooth.
@export_range(1, 4) var render_scale := 3

@export_group("Writing")
## Seconds to write one digit.
@export var write_seconds := 0.4

## Seconds for a replaced digit to burn out.
@export var fade_seconds := 0.3

@export_group("Pulse")
## How much brighter the sign swells as soul comes in.
@export var earn_swell := 0.6

## How far the sign gutters as soul is spent.
@export var spend_dip := 0.5

## Seconds for a swell or dip to settle.
@export var pulse_seconds := 0.5


class FadingStroke:
	var line: Line2D
	var life := 1.0


var _value := 0
var _strokes: Array[PackedVector2Array] = []
var _viewport: SubViewport
var _digit_lines: Array[Line2D] = []
var _write_progress: Array[float] = []
var _fading: Array[FadingStroke] = []
var _pulse := 0.0


func _ready() -> void:
	for digit in 10:
		_strokes.append(LightScript.smooth(LightScript.digit_stroke(digit), curve_steps))

	assert(material is ShaderMaterial, "The soul sign needs its glow shader as its material")

	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

	add_child(_viewport)

	_value = EconomyManager.get_soul_balance()
	_resize_digit_lines(str(_value).length())
	_write_progress.fill(1.0)

	EconomyManager.soul_balance_changed.connect(_on_soul_balance_changed)
	_fit_to_digits()
	_refresh_lines()
	set_process(false)


# Refreshing on every processing frame, the last included, leaves no faded stroke behind.
func _process(delta: float) -> void:
	_advance_writing(delta)
	_age_fading(delta)
	_pulse = move_toward(_pulse, 0.0, delta / pulse_seconds)

	_refresh_lines()

	if not _is_animating():
		set_process(false)


func _get_minimum_size() -> Vector2:
	var digits_size := Vector2(str(_value).length() * _digit_advance() - digit_gap, glyph_height)

	return digits_size + Vector2.ONE * glow_room * 2.0


# The strokes draw into the viewport as plain cores, and this sign's material blurs them into glow.
func _draw() -> void:
	draw_texture_rect(
		_viewport.get_texture(), Rect2(Vector2.ZERO, get_combined_minimum_size()), false
	)


func _on_soul_balance_changed(balance: int) -> void:
	if balance == _value:
		return

	var old_text := str(_value)
	var changed := LightScript.changed_digits(_value, balance)

	if str(balance).length() != old_text.length():
		_burn_out_all(old_text)
		_resize_digit_lines(str(balance).length())
	else:
		for index in changed:
			_burn_out(int(old_text[index]), index)

	for index in changed:
		_write_progress[index] = 0.0

	_pulse = earn_swell if balance > _value else -spend_dip
	_value = balance

	_fit_to_digits()
	_refresh_lines()
	set_process(true)


func _fit_to_digits() -> void:
	update_minimum_size()
	_viewport.size = Vector2i((get_combined_minimum_size() * render_scale).ceil())
	queue_redraw()


func _refresh_lines() -> void:
	var text := str(_value)

	for index in text.length():
		_digit_lines[index].points = LightScript.written_part(
			_placed_stroke(int(text[index]), index), _write_progress[index]
		)

	for stroke in _fading:
		stroke.line.default_color = Color(Color.WHITE, stroke.life)

	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

	var glow := material as ShaderMaterial

	glow.set_shader_parameter(&"soul_colour", SoulMote.colour_for(_value))
	glow.set_shader_parameter(&"brightness", 1.0 + _pulse)
	glow.set_shader_parameter(&"texel_scale", float(render_scale))


func _advance_writing(delta: float) -> void:
	for index in _write_progress.size():
		_write_progress[index] = minf(_write_progress[index] + delta / write_seconds, 1.0)


func _age_fading(delta: float) -> void:
	for stroke in _fading:
		stroke.life -= delta / fade_seconds

		if stroke.life <= 0.0:
			stroke.line.queue_free()

	_fading.assign(_fading.filter(func(stroke: FadingStroke) -> bool: return stroke.life > 0.0))


func _is_animating() -> bool:
	return not _fading.is_empty() or _pulse != 0.0 or _write_progress.any(_is_unwritten)


func _is_unwritten(progress: float) -> bool:
	return progress < 1.0


func _resize_digit_lines(count: int) -> void:
	while _digit_lines.size() < count:
		_digit_lines.append(_new_line())

	while _digit_lines.size() > count:
		var line: Line2D = _digit_lines.pop_back()

		line.queue_free()

	_write_progress.resize(count)


func _burn_out_all(old_text: String) -> void:
	for index in old_text.length():
		_burn_out(int(old_text[index]), index)


# Only the part already written burns out, so a digit caught mid-write never flashes whole.
func _burn_out(digit: int, index: int) -> void:
	var stroke := FadingStroke.new()
	stroke.line = _new_line()
	stroke.line.points = LightScript.written_part(
		_placed_stroke(digit, index), _write_progress[index]
	)

	_fading.append(stroke)


func _new_line() -> Line2D:
	var line := Line2D.new()
	line.width = core_width * render_scale
	line.default_color = Color.WHITE
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.antialiased = true

	_viewport.add_child(line)

	return line


func _placed_stroke(digit: int, index: int) -> PackedVector2Array:
	var glyph_scale := glyph_height / LightScript.GLYPH_BOX.y * render_scale
	var offset := (Vector2(index * _digit_advance(), 0.0) + Vector2.ONE * glow_room) * render_scale
	var placed := PackedVector2Array()

	for point in _strokes[digit]:
		placed.append(point * glyph_scale + offset)

	return placed


func _digit_advance() -> float:
	return LightScript.GLYPH_BOX.x * glyph_height / LightScript.GLYPH_BOX.y + digit_gap
