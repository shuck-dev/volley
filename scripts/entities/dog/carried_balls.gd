## The balls a dog carries, the newest held in its mouth and the rest out of sight behind it.

class_name CarriedBalls
extends Node2D

## Emitted when the player presses the ball in the mouth.
signal pressed

## The ball drawn in the mouth.
@export var mouth_sprite: Sprite2D

## The press area the player takes the ball in the mouth from.
@export var mouth_grab: GrabArea

## The front of the snout, drawn over the top of the ball in the mouth.
@export var snout: Sprite2D

## How large the ball in the mouth draws, as a share of its size loose on the court.
@export_range(0.1, 1.0) var mouth_ball_scale: float = 0.9

var _balls: Array[CarriedBall] = []
var _mouth_rest: Vector2
var _snout_rest: Vector2


func _ready() -> void:
	_mouth_rest = mouth_sprite.position
	_snout_rest = snout.position

	_empty_mouth()

	mouth_grab.grabbed.connect(pressed.emit.unbind(1))


## How many balls the dog carries, the one in its mouth included.
func count() -> int:
	return _balls.size()


## True when the dog carries no ball.
func is_empty() -> bool:
	return _balls.is_empty()


## The key of the ball in the mouth, empty when the dog carries none.
func mouth_ball_key() -> String:
	return "" if _balls.is_empty() else _balls[0].key


## The keys of every carried ball, the one in the mouth first.
func keys() -> Array[String]:
	var carried_keys: Array[String] = []

	for carried_ball: CarriedBall in _balls:
		carried_keys.append(carried_ball.key)

	return carried_keys


## Takes [param ball] into the mouth, in front of any ball already carried.
func hold(ball: Ball) -> void:
	var carried_ball := CarriedBall.new()
	carried_ball.key = ball.ball_key

	if ball.sprite != null:
		carried_ball.texture = ball.sprite.texture
		carried_ball.scale = ball.sprite.scale
		carried_ball.texture_filter = ball.sprite.texture_filter

	_balls.push_front(carried_ball)

	_show_in_mouth(carried_ball)


## Where the ball in the mouth sits in the world.
func mouth_global_position() -> Vector2:
	return mouth_sprite.global_position


## How far ahead of the dog's feet the ball in the mouth rests, for a dog facing right.
func mouth_reach() -> float:
	return _mouth_rest.x


## Lets go of the ball in the mouth, and the next one carried takes its place.
func release_mouth_ball() -> void:
	if _balls.is_empty():
		return

	_balls.pop_front()

	if _balls.is_empty():
		_empty_mouth()
	else:
		_show_in_mouth(_balls[0])


## Lets go of every ball at once.
func release_all() -> void:
	_balls.clear()

	_empty_mouth()


## Places the mouth ball and snout facing [param facing], raised or lowered by [param bob].
func place(facing: float, bob: float) -> void:
	var is_flipped: bool = facing < 0.0

	mouth_sprite.flip_h = is_flipped
	snout.flip_h = is_flipped

	mouth_sprite.position = Vector2(_mouth_rest.x * facing, _mouth_rest.y + bob)
	snout.position = Vector2(_snout_rest.x * facing, _snout_rest.y + bob)
	mouth_grab.position = mouth_sprite.position


func _show_in_mouth(carried_ball: CarriedBall) -> void:
	mouth_sprite.texture = carried_ball.texture
	mouth_sprite.scale = carried_ball.scale * mouth_ball_scale
	mouth_sprite.texture_filter = carried_ball.texture_filter

	mouth_sprite.show()
	snout.show()

	mouth_grab.input_pickable = true


func _empty_mouth() -> void:
	mouth_sprite.hide()
	snout.hide()

	mouth_grab.input_pickable = false


# A carried ball keeps its art, since its node is freed once the dog picks it up.
## One ball the dog carries.
class CarriedBall:
	var key: String = ""
	var texture: Texture2D
	var scale := Vector2.ONE
	var texture_filter: CanvasItem.TextureFilter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
