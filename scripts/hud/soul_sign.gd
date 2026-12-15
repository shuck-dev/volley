## The soul balance written in light, each changed digit burning out and written afresh.

class_name SoulSign
extends Control

# Width share, strength and whiteness of each layer, widest and faintest first.
const LIGHT_LAYERS: Array[Vector3] = [
	Vector3(1.0, 0.1, 0.0),
	Vector3(0.7, 0.18, 0.0),
	Vector3(0.45, 0.32, 0.15),
	Vector3(0.28, 0.6, 0.55),
	Vector3(0.14, 1.0, 1.0),
]

## Where soul motes leave the sign for a bought ball.
@export var mote_spawn: Marker2D

## The light each stroke's layers are drawn with, added onto what lies beneath.
@export var stroke_material: ShaderMaterial

@export_group("Glyph")
## Height of a written digit, in pixels.
@export var glyph_height := 22.0

## Space between digits, in pixels.
@export var digit_gap := 3.0

## Points added between each pair a digit's stroke passes through, so it writes as a curve.
@export_range(1, 16) var curve_steps := 6

@export_group("Stroke")
## Width of a stroke's light from edge to edge, glow included, in pixels.
@export var stroke_width := 10.0

## Radius of the light at the pen tip, in pixels.
@export var pen_tip_radius := 2.5

@export_group("Writing")
## Seconds to write one digit.
@export var write_seconds := 0.4

## Seconds for a replaced digit to burn out.
@export var fade_seconds := 0.3

@export_group("Pulse")
## How much brighter the sign swells as soul comes in.
@export var swell := 0.6

## How far the sign gutters as soul is spent.
@export var gutter := 0.5

## Seconds for a swell or gutter to settle.
@export var pulse_seconds := 0.5


## One stroke of light, layered lines from a faint wide glow to a white core.
class StrokeLight:
	extends Node2D

	var _layers: Array[Line2D] = []

	func _init(width: float, layer_material: Material) -> void:
		for layer in LIGHT_LAYERS:
			var line := Line2D.new()
			line.width = width * layer.x
			line.material = layer_material
			line.joint_mode = Line2D.LINE_JOINT_ROUND
			line.begin_cap_mode = Line2D.LINE_CAP_ROUND
			line.end_cap_mode = Line2D.LINE_CAP_ROUND

			add_child(line)

			_layers.append(line)

	## Lays every layer along `points`.
	func set_points(points: PackedVector2Array) -> void:
		for line in _layers:
			line.points = points

	## Lights every layer in `colour` at `strength`, the inner layers leaning to white.
	func set_light(colour: Color, strength: float) -> void:
		for index in _layers.size():
			var layer: Vector3 = LIGHT_LAYERS[index]
			var layer_colour := colour.lerp(Color.WHITE, layer.z)

			_layers[index].default_color = Color(layer_colour, layer.y * strength)


class FadingStroke:
	var light: StrokeLight
	var life := 1.0


var _value := 0
var _strokes: Array[PackedVector2Array] = []
var _digit_lights: Array[StrokeLight] = []
var _write_progress: Array[float] = []
var _fading: Array[FadingStroke] = []
var _pulse := 0.0


func _ready() -> void:
	for digit in 10:
		_strokes.append(LightScript.smooth(LightScript.digit_stroke(digit), curve_steps))

	_value = EconomyManager.get_soul_balance()
	_resize_digit_lights(str(_value).length())
	_write_progress.fill(1.0)

	EconomyManager.soul_balance_changed.connect(_on_soul_balance_changed)
	update_minimum_size()
	_refresh_lines()
	set_process(false)


# Refreshing on every processing frame, the last included, leaves no faded stroke behind.
func _process(delta: float) -> void:
	_advance_writing(delta)
	_age_fading(delta)
	_pulse = move_toward(_pulse, 0.0, delta / pulse_seconds)

	_refresh_lines()
	queue_redraw()

	if not _is_animating():
		set_process(false)


# The glow reaches half a stroke past each digit, so the sign leaves room for it on every side.
func _get_minimum_size() -> Vector2:
	var digits_size := Vector2(str(_value).length() * _digit_advance() - digit_gap, glyph_height)

	return digits_size + Vector2.ONE * stroke_width


func _draw() -> void:
	var colour: Color = SoulMote.colour_for(_value)
	var text := str(_value)

	for index in text.length():
		if _write_progress[index] >= 1.0:
			continue

		var stroke := _placed_stroke(int(text[index]), index)
		var written := LightScript.written_part(stroke, _write_progress[index])

		if not written.is_empty():
			_draw_pen_tip(written[written.size() - 1], colour)


func _on_soul_balance_changed(balance: int) -> void:
	if balance == _value:
		return

	var old_text := str(_value)
	var changed := LightScript.changed_digits(_value, balance)

	if str(balance).length() != old_text.length():
		_burn_out_all(old_text)
		_resize_digit_lights(str(balance).length())
	else:
		for index in changed:
			_burn_out(int(old_text[index]), index)

	for index in changed:
		_write_progress[index] = 0.0

	_pulse = swell if balance > _value else -gutter
	_value = balance

	update_minimum_size()
	_refresh_lines()
	set_process(true)


func _refresh_lines() -> void:
	var colour: Color = SoulMote.colour_for(_value)
	var brightness := 1.0 + _pulse
	var text := str(_value)

	for index in text.length():
		var light := _digit_lights[index]

		light.set_points(
			LightScript.written_part(
				_placed_stroke(int(text[index]), index), _write_progress[index]
			)
		)
		light.set_light(colour, brightness)

	for stroke in _fading:
		stroke.light.set_light(colour, stroke.life)


func _advance_writing(delta: float) -> void:
	for index in _write_progress.size():
		_write_progress[index] = minf(_write_progress[index] + delta / write_seconds, 1.0)


func _age_fading(delta: float) -> void:
	for stroke in _fading:
		stroke.life -= delta / fade_seconds

		if stroke.life <= 0.0:
			stroke.light.queue_free()

	_fading.assign(_fading.filter(func(stroke: FadingStroke) -> bool: return stroke.life > 0.0))


func _is_animating() -> bool:
	return not _fading.is_empty() or _pulse != 0.0 or _write_progress.any(_is_unwritten)


func _is_unwritten(progress: float) -> bool:
	return progress < 1.0


func _resize_digit_lights(count: int) -> void:
	while _digit_lights.size() < count:
		_digit_lights.append(_new_stroke_light())

	while _digit_lights.size() > count:
		var light: StrokeLight = _digit_lights.pop_back()

		light.queue_free()

	_write_progress.resize(count)


func _burn_out_all(old_text: String) -> void:
	for index in old_text.length():
		_burn_out(int(old_text[index]), index)


# Only the part already written burns out, so a digit caught mid-write never flashes whole.
func _burn_out(digit: int, index: int) -> void:
	var stroke := FadingStroke.new()
	stroke.light = _new_stroke_light()
	stroke.light.set_points(
		LightScript.written_part(_placed_stroke(digit, index), _write_progress[index])
	)

	_fading.append(stroke)


func _new_stroke_light() -> StrokeLight:
	var light := StrokeLight.new(stroke_width, stroke_material)

	add_child(light)

	return light


func _placed_stroke(digit: int, index: int) -> PackedVector2Array:
	var glyph_scale := glyph_height / LightScript.GLYPH_BOX.y
	var offset := Vector2(index * _digit_advance(), 0.0) + Vector2.ONE * stroke_width * 0.5
	var placed := PackedVector2Array()

	for point in _strokes[digit]:
		placed.append(point * glyph_scale + offset)

	return placed


func _digit_advance() -> float:
	return LightScript.GLYPH_BOX.x * glyph_height / LightScript.GLYPH_BOX.y + digit_gap


func _draw_pen_tip(tip: Vector2, colour: Color) -> void:
	draw_circle(tip, pen_tip_radius, Color(colour, 0.3))
	draw_circle(tip, pen_tip_radius * 0.5, Color(Color.WHITE, 0.8))
