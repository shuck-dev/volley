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

## Whether a refused turn flashes a real light.
static var is_flash_enabled: bool = false

## Whether a refused turn warms its surroundings with a glow.
static var is_glow_enabled: bool = false

## The sparks thrown off the pointer's tip when a turn is refused.
@export var spark: CPUParticles2D

## The light the sparks throw when a turn is refused.
@export var flash: PointLight2D

## The warm glow the sparks cast when a turn is refused.
@export var glow: ShaderMaterial

## The area a click or scroll turns the knob from.
@export var hit_area: DialInset

## The highest notch on the knob.
@export var highest_notch: int = 5

@export_group("Look")
## The knob's radius in pixels.
@export var radius: float = 11.0

## The knob's body.
@export var body_colour: Color = Color(0.36, 0.4, 0.47)

## The rim.
@export var ink_colour: Color = Color(0.16, 0.18, 0.23)

## The pointer line on the knob's face.
@export var pointer_colour: Color = Color(0.94, 0.89, 0.78)

@export_group("Spark light")
## How long the flash and the glow take to die out.
@export var light_seconds: float = 0.6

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
var _flash_tween: Tween


func _unhandled_input(event: InputEvent) -> void:
	var mouse_button := event as InputEventMouseButton

	if mouse_button == null or not mouse_button.pressed or not is_visible_in_tree():
		return

	if not hit_area.contains_point(get_global_mouse_position()):
		return

	var local_position: Vector2 = to_local(get_global_mouse_position())

	match mouse_button.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			turn(1)

		MOUSE_BUTTON_WHEEL_DOWN:
			turn(-1)

		MOUSE_BUTTON_LEFT:
			turn(1 if local_position.x >= 0.0 else -1)

		_:
			return

	get_viewport().set_input_as_handled()


func _draw() -> void:
	var pointer := Vector2.from_angle(_pointer_angle()) * radius

	draw_circle(Vector2.ZERO, radius, body_colour, true, -1.0, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, ink_colour, 2.0, true)
	draw_line(
		pointer * _POINTER_INNER_RATIO, pointer * _POINTER_OUTER_RATIO, pointer_colour, 2.0, true
	)


## Turns the knob by a number of notches, refusing with a jolt and sparks when the notch is locked.
func turn(notches: int) -> void:
	var target: int = notch + notches

	if target < 1 or target > highest_notch:
		return

	if target > unlocked_notches:
		_refuse(signf(notches))

		return

	notch = target

	turned.emit(notch)


func _pointer_angle() -> float:
	var weight: float = float(notch - 1) / float(maxi(highest_notch - 1, 1))

	return lerpf(_SWEEP_START, _SWEEP_END, weight) + _jolt * _JOLT_ANGLE * _jolt_direction


func _refuse(direction: float) -> void:
	_jolt_direction = direction
	_jolt = 1.0

	if _jolt_tween != null:
		_jolt_tween.kill()

	_jolt_tween = create_tween().set_trans(Tween.TRANS_BACK)
	_jolt_tween.tween_property(self, "_jolt", 0.0, _JOLT_SECONDS)

	var outward := Vector2.from_angle(_pointer_angle())

	spark.position = outward * radius
	spark.direction = outward + outward.orthogonal() * direction + Vector2.UP * _SPARK_LIFT
	spark.restart()

	if is_flash_enabled:
		_flash_light()

	if is_glow_enabled:
		_flash_glow()


func _flash_light() -> void:
	flash.position = spark.position
	flash.texture_scale = 1.0
	flash.enabled = true

	# A mix light darkens as its energy drops, so the flash dies out by shrinking instead.
	if _flash_tween != null:
		_flash_tween.kill()

	_flash_tween = create_tween()
	_flash_tween.tween_property(flash, "texture_scale", 0.01, light_seconds).set_ease(Tween.EASE_IN)
	_flash_tween.tween_callback(flash.set_enabled.bind(false))


func _flash_glow() -> void:
	glow.set_shader_parameter(&"light_position", spark.global_position)

	create_tween().tween_method(_set_glow_energy, 1.0, 0.0, light_seconds)


func _set_glow_energy(energy: float) -> void:
	glow.set_shader_parameter(&"light_energy", energy)
