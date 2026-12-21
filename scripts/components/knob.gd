## A knob the player turns a notch at a time by click or scroll, its hand pointing at the setting.
## A notch past the unlocked ones refuses to turn, jolting and throwing sparks off its hand.

class_name Knob
extends Node2D

## Emitted with the new notch each time the knob turns.
signal turned(notch: int)

# Sparks are a one-time surprise, so every knob shares whether the session has seen them.
static var _has_sparked: bool = false

## The sparks thrown off the hand's tip when a turn is refused.
@export var spark: CPUParticles2D

## The glow the sparks cast when a turn is refused.
@export var glow: ShaderMaterial

## The area a click or scroll turns the knob from.
@export var hit_area: DialInset

## The highest notch on the knob.
@export var highest_notch: int = 5

## How long clicks keep a reversed direction after the last click, in seconds.
@export var click_memory_seconds: float = 5.0

@export_group("Body")
## The knob's radius in pixels.
@export var radius: float = 11.0

## The knob's body.
@export var body_colour: Color = Color(0.36, 0.4, 0.47)

## The rim.
@export var ink_colour: Color = Color(0.16, 0.18, 0.23)

@export_group("Pointer")
## The pointer line on the knob's face.
@export var pointer_colour: Color = Color(0.94, 0.89, 0.78)

## Where the pointer line starts, as a fraction of the radius.
@export var pointer_inner_ratio: float = 0.2

## Where the pointer line ends, as a fraction of the radius.
@export var pointer_outer_ratio: float = 0.9

@export_group("Hand")
## How far the hand reaches from the knob's centre, in pixels.
@export var hand_length: float = 40.0

## The hand that reaches out from the knob to the setting.
@export var hand_colour: Color = Color(0.16, 0.18, 0.23)

@export_group("Spark")
## How far a refused turn jolts the hand, in radians.
@export var jolt_angle: float = 0.2

## How long a refused turn's jolt takes to settle, in seconds.
@export var jolt_seconds: float = 0.18

## How strongly the sparks fly upward.
@export var spark_lift: float = 2.0

## How long the glow takes to die out.
@export var glow_seconds: float = 0.35

## The notch the knob is set to.
var notch: int = 1:
	set(value):
		notch = value
		queue_redraw()

## The highest notch the knob turns to, past which a turn is refused.
var unlocked_notches: int = 1

## How far along the dial's sweep each notch points, from 0 to 1, first notch first.
var notch_weights: Array[float] = []:
	set(value):
		notch_weights = value
		queue_redraw()

var _jolt: float = 0.0:
	set(value):
		_jolt = value
		queue_redraw()

var _jolt_direction: float = 1.0
var _are_clicks_reversed: bool = false
var _last_click_msec: int = 0
var _jolt_tween: Tween
var _glow_tween: Tween


func _unhandled_input(event: InputEvent) -> void:
	var mouse_button := event as InputEventMouseButton

	if mouse_button == null or not mouse_button.pressed:
		return

	var mouse_position: Vector2 = get_global_mouse_position()

	if not hit_area.contains_point(mouse_position):
		return

	if turn_from_press(mouse_button.button_index, mouse_position):
		get_viewport().set_input_as_handled()


func _draw() -> void:
	var outward := Vector2.from_angle(_pointer_angle())
	var pointer: Vector2 = outward * radius

	draw_line(Vector2.ZERO, outward * hand_length, hand_colour, 2.0, true)
	draw_circle(Vector2.ZERO, radius, body_colour, true, -1.0, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, ink_colour, 2.0, true)
	draw_line(
		pointer * pointer_inner_ratio, pointer * pointer_outer_ratio, pointer_colour, 2.0, true
	)


## Turns the knob for a mouse press at a world position, returning whether the press was taken.
func turn_from_press(button: MouseButton, mouse_position: Vector2) -> bool:
	if not is_visible_in_tree() or not hit_area.is_open():
		return false

	var clockwise: int = _clockwise_for_press(button, mouse_position)

	if clockwise == 0:
		return false

	var notch_direction: int = clockwise * _clockwise_per_notch()

	if button == MOUSE_BUTTON_LEFT:
		notch_direction = _click_direction_with_bounce(clockwise)

	if notch_direction > 0:
		turn_up()
	else:
		turn_down()

	return true


## Turns the knob one notch up, refusing with a jolt when that notch is locked.
func turn_up() -> void:
	_turn(1)


## Turns the knob one notch down.
func turn_down() -> void:
	_turn(-1)


## Snaps the knob back to its first notch, throwing sparks off its hand.
func spring_back() -> void:
	var direction: float = -_clockwise_per_notch()

	notch = 1

	_jolt_pointer(direction)
	_throw_sparks(direction)
	_glow()


func _clockwise_for_press(button: MouseButton, mouse_position: Vector2) -> int:
	match button:
		MOUSE_BUTTON_WHEEL_UP:
			return 1

		MOUSE_BUTTON_WHEEL_DOWN:
			return -1

		MOUSE_BUTTON_LEFT:
			var is_right_half: bool = to_local(mouse_position).x >= 0.0

			return 1 if is_right_half else -1

	return 0


func _turn(direction: int) -> void:
	var target: int = notch + direction

	if target < 1 or target > highest_notch:
		return

	if target > unlocked_notches:
		_refuse(direction)

		return

	notch = target

	turned.emit(notch)


func _notch_weight(at_notch: int) -> float:
	if notch_weights.size() >= highest_notch:
		return notch_weights[at_notch - 1]

	return DialGauge.sweep_weight(at_notch, 1.0, highest_notch)


# Bouncing at an open end keeps a click from stopping dead.
func _click_direction_with_bounce(clockwise: int) -> int:
	_forget_reversal_if_idle()

	var clicked_clockwise: int = -clockwise if _are_clicks_reversed else clockwise
	var notch_direction: int = clicked_clockwise * _clockwise_per_notch()

	# A click bounces only when the way back is open, so with nowhere open a locked notch refuses it.
	if not _is_open(notch + notch_direction) and _is_open(notch - notch_direction):
		_are_clicks_reversed = not _are_clicks_reversed
		notch_direction = -notch_direction

	return notch_direction


func _is_open(at_notch: int) -> bool:
	return at_notch >= 1 and at_notch <= unlocked_notches


func _forget_reversal_if_idle() -> void:
	var now_msec: int = Time.get_ticks_msec()

	if now_msec - _last_click_msec > click_memory_seconds * 1000.0:
		_are_clicks_reversed = false

	_last_click_msec = now_msec


func _clockwise_per_notch() -> int:
	return 1 if _notch_weight(highest_notch) >= _notch_weight(1) else -1


func _pointer_angle() -> float:
	var jolt_offset: float = _jolt * jolt_angle * _jolt_direction

	return DialGauge.sweep_angle(_notch_weight(notch)) + jolt_offset


func _refuse(notch_direction: int) -> void:
	var direction: float = notch_direction * _clockwise_per_notch()

	_jolt_pointer(direction)

	if _has_sparked:
		return

	_has_sparked = true
	_throw_sparks(direction)
	_glow()


func _jolt_pointer(direction: float) -> void:
	_jolt_direction = direction
	_jolt = 1.0

	if _jolt_tween != null:
		_jolt_tween.kill()

	_jolt_tween = create_tween().set_trans(Tween.TRANS_BACK)
	_jolt_tween.tween_property(self, "_jolt", 0.0, jolt_seconds)


func _throw_sparks(direction: float) -> void:
	var outward := Vector2.from_angle(_pointer_angle())

	spark.position = outward * hand_length
	spark.direction = outward + outward.orthogonal() * direction + Vector2.UP * spark_lift
	spark.restart()


func _glow() -> void:
	glow.set_shader_parameter(&"light_position", spark.global_position)

	if _glow_tween != null:
		_glow_tween.kill()

	_glow_tween = create_tween()
	_glow_tween.tween_method(_set_glow_energy, 1.0, 0.0, glow_seconds)


func _set_glow_energy(energy: float) -> void:
	glow.set_shader_parameter(&"light_energy", energy)
