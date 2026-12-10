## A knob the player turns a notch at a time by click or scroll.
## A notch past the unlocked ones refuses to turn and throws a spark.

class_name Knob
extends Node2D

signal turned(notch: int)

const _SWEEP_START: float = PI * 0.75
const _SWEEP_END: float = PI * 2.25
const _HIT_MARGIN: float = 4.0
const _SPARK_SECONDS: float = 0.45
const _SPARK_RAYS: int = 7
const _SPARK_REACH_RATIO: float = 1.1

## The knob's radius in pixels.
@export var radius: float = 11.0

## The highest notch on the knob.
@export var highest_notch: int = 5

## The knob's body.
@export var body_colour: Color = Color(0.36, 0.4, 0.47)

## The rim and the pointer groove.
@export var ink_colour: Color = Color(0.16, 0.18, 0.23)

## The pointer line on the knob's face.
@export var pointer_colour: Color = Color(0.94, 0.89, 0.78)

## The spark a refused turn throws.
@export var spark_colour: Color = Color(1.0, 0.5, 0.08)

## The notch the knob is set to.
var notch: int = 1:
	set(value):
		notch = value
		queue_redraw()

## The highest notch the knob turns to, past which a turn sparks.
var unlocked_notches: int = 1

var _spark_strength: float = 0.0:
	set(value):
		_spark_strength = value
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var mouse_button := event as InputEventMouseButton

	if mouse_button == null or not mouse_button.pressed or not is_visible_in_tree():
		return

	var local_position: Vector2 = to_local(get_global_mouse_position())

	if local_position.length() > radius + _HIT_MARGIN:
		return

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
	var pointer := Vector2.from_angle(_angle_for(notch)) * radius

	draw_circle(Vector2.ZERO, radius, body_colour)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, ink_colour, 2.0)
	draw_line(pointer * 0.2, pointer * 0.9, pointer_colour, 2.0)
	_draw_spark()


## Turns the knob by a number of notches, sparking instead when the target notch is still locked.
func turn(notches: int) -> void:
	var target: int = notch + notches

	if target < 1 or target > highest_notch:
		return

	if target > unlocked_notches:
		_spark()

		return

	notch = target

	turned.emit(notch)


func _angle_for(value: int) -> float:
	var weight: float = float(value - 1) / float(maxi(highest_notch - 1, 1))

	return lerpf(_SWEEP_START, _SWEEP_END, weight)


func _spark() -> void:
	_spark_strength = 1.0

	create_tween().tween_property(self, "_spark_strength", 0.0, _SPARK_SECONDS)


func _draw_spark() -> void:
	if _spark_strength <= 0.0:
		return

	var colour := Color(spark_colour, _spark_strength)
	var reach: float = radius * _SPARK_REACH_RATIO * (1.5 - _spark_strength)

	for ray in _SPARK_RAYS:
		var direction := Vector2.from_angle(TAU * ray / _SPARK_RAYS + _spark_strength)

		draw_line(direction * radius, direction * (radius + reach), colour, 3.0)
