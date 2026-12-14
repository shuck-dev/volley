## The balls a dog carries, one in its mouth and the rest swelling its cheeks.

class_name CarriedBalls
extends Node2D

## Emitted when the player presses the ball in the mouth.
signal pressed

## How long the next ball takes to roll from the cheeks into the mouth, in seconds.
@export var roll_seconds: float = 0.25

@export_group("Mouth")
## The ball drawn in the mouth.
@export var mouth_sprite: Sprite2D

## The press area the player takes the ball in the mouth from.
@export var mouth_grab: GrabArea

## The open mouth drawn behind the ball it holds.
@export var gape: Sprite2D

## The muzzle and nose drawn over the top of the ball in the mouth.
@export var jowls: Sprite2D

## How large the ball in the mouth draws, as a share of its size loose on the court.
@export_range(0.1, 1.0) var mouth_ball_scale: float = 0.45

@export_group("Cheeks")
## The cheeks, one frame of swelling for each ball held behind the one in the mouth.
@export var cheeks: AnimatedSprite2D

## How far the cheeks overshoot their new size when a ball goes in or comes out.
@export_range(0.0, 0.9) var swell_overshoot: float = 0.15

## How long the cheeks take to settle at their new size, in seconds.
@export var swell_seconds: float = 0.15

var _balls: Array[CarriedBall] = []
var _cheek_rest: Vector2
var _mouth_rest: Vector2
var _cheek_position: Vector2
var _mouth_position: Vector2
var _roll_progress: float = 1.0
var _roll_tween: Tween
var _cheek_scale: Vector2
var _swell_tween: Tween


func _ready() -> void:
	_cheek_rest = cheeks.position
	_cheek_scale = cheeks.scale
	_mouth_rest = mouth_sprite.position

	mouth_sprite.hide()
	gape.hide()
	jowls.hide()
	cheeks.hide()

	mouth_grab.input_pickable = false
	mouth_grab.grabbed.connect(pressed.emit.unbind(1))


func count() -> int:
	return _balls.size()


func is_empty() -> bool:
	return _balls.is_empty()


## The key of the ball in the mouth, empty when the dog carries none.
func mouth_ball_key() -> String:
	return "" if _balls.is_empty() else _balls[0].key


func keys() -> Array[String]:
	var carried_keys: Array[String] = []

	for carried_ball: CarriedBall in _balls:
		carried_keys.append(carried_ball.key)

	return carried_keys


## Takes `ball` into the mouth, pushing any ball already there back into the cheeks.
func hold(ball: Ball) -> void:
	var carried_ball := CarriedBall.new()
	carried_ball.key = ball.ball_key

	if ball.sprite != null:
		carried_ball.texture = ball.sprite.texture
		carried_ball.scale = ball.sprite.scale
		carried_ball.texture_filter = ball.sprite.texture_filter

	_balls.push_front(carried_ball)

	_stop_roll()
	_show_in_mouth(carried_ball)
	_refresh_cheeks()

	if _balls.size() > 1:
		_bounce_cheeks(1.0 + swell_overshoot)


## Where the ball in the mouth sits in the world.
func mouth_global_position() -> Vector2:
	return mouth_sprite.global_position


## Lets go of the ball in the mouth, and the next one rolls forward out of the cheeks.
func release_mouth_ball() -> void:
	if _balls.is_empty():
		return

	_balls.pop_front()

	if _balls.is_empty():
		_empty_mouth()

		return

	_show_in_mouth(_balls[0])
	_refresh_cheeks()
	_bounce_cheeks(1.0 - swell_overshoot)
	_roll_forward()


## Lets go of every ball at once.
func release_all() -> void:
	_balls.clear()

	_empty_mouth()


## Places the mouth ball and cheeks for a dog facing `facing`, raised or lowered by `bob`.
func place(facing: float, bob: float) -> void:
	var is_flipped: bool = facing < 0.0

	mouth_sprite.flip_h = is_flipped
	gape.flip_h = is_flipped
	jowls.flip_h = is_flipped
	cheeks.flip_h = is_flipped

	_cheek_position = Vector2(_cheek_rest.x * facing, _cheek_rest.y + bob)
	_mouth_position = Vector2(_mouth_rest.x * facing, _mouth_rest.y + bob)

	_place_parts()


func _show_in_mouth(carried_ball: CarriedBall) -> void:
	mouth_sprite.texture = carried_ball.texture
	mouth_sprite.scale = carried_ball.scale * mouth_ball_scale
	mouth_sprite.texture_filter = carried_ball.texture_filter

	mouth_sprite.show()
	gape.show()
	jowls.show()

	mouth_grab.input_pickable = true


func _empty_mouth() -> void:
	mouth_sprite.hide()
	gape.hide()
	jowls.hide()

	mouth_grab.input_pickable = false

	_stop_roll()
	_rest_cheeks()
	_refresh_cheeks()


func _refresh_cheeks() -> void:
	var held_behind: int = _balls.size() - 1

	cheeks.visible = held_behind > 0

	if held_behind > 0:
		var step_count: int = cheeks.sprite_frames.get_frame_count(cheeks.animation)

		cheeks.frame = mini(held_behind, step_count) - 1


# The cheeks jump to `start_ratio` of their size and spring back, so a step reads at a glance.
func _bounce_cheeks(start_ratio: float) -> void:
	_rest_cheeks()

	if not cheeks.visible:
		return

	cheeks.scale = _cheek_scale * start_ratio

	_swell_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_swell_tween.tween_property(cheeks, "scale", _cheek_scale, swell_seconds)


func _rest_cheeks() -> void:
	if _swell_tween != null and _swell_tween.is_valid():
		_swell_tween.kill()

	cheeks.scale = _cheek_scale


func _roll_forward() -> void:
	_stop_roll()
	_set_roll_progress(0.0)

	_roll_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_roll_tween.tween_method(_set_roll_progress, 0.0, 1.0, roll_seconds)


# A roll cut short settles at the mouth, so the next ball held never starts partway along it.
func _stop_roll() -> void:
	if _roll_tween != null and _roll_tween.is_valid():
		_roll_tween.kill()

	_set_roll_progress(1.0)


func _set_roll_progress(progress: float) -> void:
	_roll_progress = progress

	_place_parts()


# The cheeks, mouth and press area follow the dog, and a surfacing ball rides out of the cheeks.
func _place_parts() -> void:
	cheeks.position = _cheek_position
	gape.position = _mouth_position
	jowls.position = _mouth_position
	mouth_sprite.position = _cheek_position.lerp(_mouth_position, _roll_progress)
	mouth_grab.position = mouth_sprite.position


# A carried ball keeps its art, since its node is freed once the dog picks it up.
class CarriedBall:
	var key: String = ""
	var texture: Texture2D
	var scale := Vector2.ONE
	var texture_filter := CanvasItem.TEXTURE_FILTER_PARENT_NODE
