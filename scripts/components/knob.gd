## A knob the player turns a notch at a time by click or scroll.
## A notch past the unlocked ones refuses to turn, jolting and throwing sparks off its pointer.

class_name Knob
extends Node2D

## Emitted with the new notch each time the knob turns.
signal turned(notch: int)

const _SWEEP_START: float = PI * 0.75
const _SWEEP_END: float = PI * 2.25
const _POINTER_INNER_RATIO: float = 0.2
const _POINTER_OUTER_RATIO: float = 0.9
const _JOLT_ANGLE: float = 0.2
const _JOLT_SECONDS: float = 0.18
const _SPARK_LIFT: float = 2.0

# Sparks are a one-time surprise, so every knob shares whether the session has seen them.
static var _has_sparked: bool = false

## The sparks thrown off the pointer's tip when a turn is refused.
@export var spark: CPUParticles2D

## The glow the sparks cast when a turn is refused.
@export var glow: ShaderMaterial

## The area a click or scroll turns the knob from.
@export var hit_area: DialInset

## The highest notch on the knob.
@export var highest_notch: int = 5

## Whether the notches climb anticlockwise, so the first notch sits at the clockwise end.
@export var is_mirrored: bool = false

@export_group("Look")
## The knob's radius in pixels.
@export var radius: float = 11.0

## The knob's body.
@export var body_colour: Color = Color(0.36, 0.4, 0.47)

## The rim.
@export var ink_colour: Color = Color(0.16, 0.18, 0.23)

## The pointer line on the knob's face.
@export var pointer_colour: Color = Color(0.94, 0.89, 0.78)

## How long the glow takes to die out.
@export var glow_seconds: float = 0.35

## The notch the knob is set to.
var notch: int = 1:
	set(value):
		notch = value
		queue_redraw()

## The highest notch the knob turns to, past which a turn is refused.
var unlocked_notches: int = 1

var _jolt: float = 0.0:
	set(value):
		_jolt = value
		queue_redraw()

var _jolt_direction: float = 1.0
var _jolt_tween: Tween
var _glow_tween: Tween


func _unhandled_input(event: InputEvent) -> void:
	var mouse_button := event as InputEventMouseButton

	if mouse_button == null or not mouse_button.pressed or not is_visible_in_tree():
		return

	var mouse_position: Vector2 = get_global_mouse_position()

	if not hit_area.contains_point(mouse_position):
		return

	var direction: int = _direction_for_press(mouse_button.button_index, mouse_position)

	if is_mirrored:
		direction = -direction

	if direction == 0:
		return

	if direction > 0:
		turn_up()
	else:
		turn_down()

	get_viewport().set_input_as_handled()


func _draw() -> void:
	var pointer := Vector2.from_angle(_pointer_angle()) * radius

	draw_circle(Vector2.ZERO, radius, body_colour, true, -1.0, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, ink_colour, 2.0, true)
	draw_line(
		pointer * _POINTER_INNER_RATIO, pointer * _POINTER_OUTER_RATIO, pointer_colour, 2.0, true
	)


## Turns the knob one notch up, refusing with a jolt when that notch is locked.
func turn_up() -> void:
	_turn(1)


## Turns the knob one notch down.
func turn_down() -> void:
	_turn(-1)


func _direction_for_press(button: MouseButton, mouse_position: Vector2) -> int:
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


func _pointer_angle() -> float:
	var weight: float = DialGauge.sweep_weight(notch, 1.0, highest_notch)

	if is_mirrored:
		weight = 1.0 - weight

	return lerpf(_SWEEP_START, _SWEEP_END, weight) + _jolt * _JOLT_ANGLE * _jolt_direction


func _refuse(notch_direction: float) -> void:
	var direction: float = -notch_direction if is_mirrored else notch_direction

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
	_jolt_tween.tween_property(self, "_jolt", 0.0, _JOLT_SECONDS)


func _throw_sparks(direction: float) -> void:
	var outward := Vector2.from_angle(_pointer_angle())

	spark.position = outward * radius
	spark.direction = outward + outward.orthogonal() * direction + Vector2.UP * _SPARK_LIFT
	spark.restart()


func _glow() -> void:
	glow.set_shader_parameter(&"light_position", spark.global_position)

	if _glow_tween != null:
		_glow_tween.kill()

	_glow_tween = create_tween()
	_glow_tween.tween_method(_set_glow_energy, 1.0, 0.0, glow_seconds)


func _set_glow_energy(energy: float) -> void:
	glow.set_shader_parameter(&"light_energy", energy)
