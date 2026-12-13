## The feeder's hopper: the shape of its tube row, the art that draws it, and the balls it shows.

class_name Hopper
extends RefCounted

var _shape := HopperLayout.new()
var _art: HopperPainter


func _init(
	body_texture: Texture2D,
	tube_texture: Texture2D,
	tube_rim_texture: Texture2D,
	loaded_ball_colour: Color
) -> void:
	_art = HopperPainter.new(body_texture, tube_texture, tube_rim_texture, loaded_ball_colour)


## Sets the hopper's shape from the feeder's tunables and where its row stands.
func configure(capacity: int, balls_per_tube: int, tube_width: float, foot: Vector2) -> void:
	_shape.capacity = capacity
	_shape.balls_per_tube = balls_per_tube
	_shape.tube_width = tube_width
	_shape.foot = foot


## How many loaded balls the stack shows, clamping a save that holds more than fit.
func visible_count(loaded: Array[String]) -> int:
	return mini(loaded.size(), _shape.capacity)


## The drawn top ball's key, which the caller only asks for once a ball is loaded.
func top_key(loaded: Array[String]) -> String:
	return loaded[visible_count(loaded) - 1]


func grab_rect() -> Rect2:
	return _shape.grab_rect()


func body_width() -> float:
	return _shape.body_width()


func serve_mouth() -> Vector2:
	return _shape.serve_mouth()


func dial_cap() -> Vector2:
	return _shape.dial_cap()


## Paints the shape and the balls the stack shows.
func paint(canvas: CanvasItem, loaded: Array[String]) -> void:
	_art.paint(canvas, _shape, loaded, visible_count(loaded))
