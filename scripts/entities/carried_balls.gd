## The balls a dog carries, one in its mouth and the rest swelling its cheeks.

class_name CarriedBalls
extends Node2D

## Emitted when the player presses the ball in the mouth.
signal pressed


# A carried ball keeps its art, since its node is freed once the dog picks it up.
class FetchedBall:
	var key: String = ""
	var texture: Texture2D
	var scale := Vector2.ONE
	var texture_filter := CanvasItem.TEXTURE_FILTER_PARENT_NODE


## The ball drawn in the mouth.
@export var mouth_ball: Sprite2D

## The press area the player takes the ball in the mouth from.
@export var mouth_grab: GrabArea

## The cheeks drawn swollen around the balls held behind the one in the mouth.
@export var cheeks: Sprite2D

## The swollen cheeks for one, two and three balls held behind the mouth.
@export var cheek_steps: Array[Texture2D] = []

## How long the next ball takes to roll from the cheeks into the mouth, in seconds.
@export var surface_seconds: float = 0.25

var _fetched: Array[FetchedBall] = []
var _cheek_rest: Vector2
var _cheek_position: Vector2
var _mouth_position: Vector2
var _surface_progress: float = 1.0
var _surface_tween: Tween


func _ready() -> void:
	_cheek_rest = cheeks.position

	mouth_ball.hide()
	cheeks.hide()

	mouth_grab.input_pickable = false
	mouth_grab.grabbed.connect(pressed.emit.unbind(1))


func count() -> int:
	return _fetched.size()


func is_empty() -> bool:
	return _fetched.is_empty()


## The key of the ball in the mouth, empty when the dog carries none.
func front_key() -> String:
	return "" if _fetched.is_empty() else _fetched[0].key


func keys() -> Array[String]:
	var carried_keys: Array[String] = []

	for fetched: FetchedBall in _fetched:
		carried_keys.append(fetched.key)

	return carried_keys


## Takes `ball` in, into the mouth when it is empty and into the cheeks after that.
func hold(ball: Ball) -> void:
	var fetched := FetchedBall.new()
	fetched.key = ball.ball_key

	if ball.sprite != null:
		fetched.texture = ball.sprite.texture
		fetched.scale = ball.sprite.scale
		fetched.texture_filter = ball.sprite.texture_filter

	_fetched.append(fetched)

	if _fetched.size() == 1:
		_show_in_mouth(fetched)

	_refresh_cheeks()


## Lets go of the ball in the mouth, and the next one rolls forward out of the cheeks.
func release_front() -> void:
	if _fetched.is_empty():
		return

	_fetched.pop_front()

	if _fetched.is_empty():
		_empty_mouth()

		return

	_show_in_mouth(_fetched[0])
	_refresh_cheeks()
	_roll_forward()


## Lets go of every ball at once.
func clear() -> void:
	_fetched.clear()

	_empty_mouth()


## Places the mouth ball and cheeks for a dog facing `facing`, raised or lowered by `bob`.
func place(facing: float, mouth_position: Vector2, bob: float) -> void:
	var is_flipped: bool = facing < 0.0

	mouth_ball.flip_h = is_flipped
	cheeks.flip_h = is_flipped

	_cheek_position = Vector2(_cheek_rest.x * facing, _cheek_rest.y + bob)
	_mouth_position = Vector2(mouth_position.x * facing, mouth_position.y + bob)

	_place_mouth_ball()


func _show_in_mouth(fetched: FetchedBall) -> void:
	mouth_ball.texture = fetched.texture
	mouth_ball.scale = fetched.scale
	mouth_ball.texture_filter = fetched.texture_filter

	mouth_ball.show()

	mouth_grab.input_pickable = true


func _empty_mouth() -> void:
	mouth_ball.hide()

	mouth_grab.input_pickable = false

	_stop_roll()
	_refresh_cheeks()


func _refresh_cheeks() -> void:
	var held_behind: int = _fetched.size() - 1

	cheeks.visible = held_behind > 0

	if held_behind > 0 and not cheek_steps.is_empty():
		cheeks.texture = cheek_steps[mini(held_behind, cheek_steps.size()) - 1]


func _roll_forward() -> void:
	_stop_roll()
	_set_surface_progress(0.0)

	_surface_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_surface_tween.tween_method(_set_surface_progress, 0.0, 1.0, surface_seconds)


# A roll cut short settles at the mouth, so the next ball held never starts partway along it.
func _stop_roll() -> void:
	if _surface_tween != null and _surface_tween.is_valid():
		_surface_tween.kill()

	_set_surface_progress(1.0)


func _set_surface_progress(progress: float) -> void:
	_surface_progress = progress

	_place_mouth_ball()


# The mouth ball rides from the cheeks to the mouth while it surfaces.
func _place_mouth_ball() -> void:
	cheeks.position = _cheek_position
	mouth_ball.position = _cheek_position.lerp(_mouth_position, _surface_progress)
	mouth_grab.position = mouth_ball.position
