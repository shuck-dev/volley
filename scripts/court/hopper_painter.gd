## Draws the feeder's chassis, tubes and loaded balls for a hopper layout.

class_name HopperPainter
extends RefCounted

## The art is exported at twice the size it is drawn.
const ART_SCALE: float = 2.0

var _body_texture: Texture2D
var _tube_texture: Texture2D
var _tube_rim_texture: Texture2D
var _loaded_ball_colour: Color


func _init(
	body_texture: Texture2D,
	tube_texture: Texture2D,
	tube_rim_texture: Texture2D,
	loaded_ball_colour: Color
) -> void:
	_body_texture = body_texture
	_tube_texture = tube_texture
	_tube_rim_texture = tube_rim_texture
	_loaded_ball_colour = loaded_ball_colour


## Paints the chassis and the tubes, showing the first `visible_count` balls.
func paint(
	canvas: CanvasItem, layout: HopperLayout, loaded: Array[String], visible_count: int
) -> void:
	# The test checkout has no LFS blobs, so none of the art loads and nothing draws.
	if _body_texture == null:
		return

	_paint_body(canvas, layout)

	for tube in layout.tube_count():
		_paint_tube(canvas, layout, tube, loaded, visible_count)


func _paint_body(canvas: CanvasItem, layout: HopperLayout) -> void:
	var art_size: Vector2 = _body_texture.get_size() / ART_SCALE

	assert(art_size.x == HopperLayout.BODY_WIDTH, "the chassis art is 80 wide at its drawn size")

	var left: float = layout.body_left()
	var bay: float = layout.bay_width()
	var middle_left: float = HopperLayout.BODY_MIDDLE_LEFT
	var middle_width: float = HopperLayout.BODY_MIDDLE_RIGHT - middle_left
	var right_width: float = art_size.x - HopperLayout.BODY_MIDDLE_RIGHT
	var height: float = HopperLayout.BODY_HEIGHT

	_paint_slice(canvas, 0.0, middle_left, Rect2(left, HopperLayout.BODY_TOP, middle_left, height))
	_paint_slice(
		canvas,
		middle_left,
		middle_width,
		Rect2(left + middle_left, HopperLayout.BODY_TOP, middle_width + bay, height)
	)
	_paint_slice(
		canvas,
		HopperLayout.BODY_MIDDLE_RIGHT,
		right_width,
		Rect2(
			left + HopperLayout.BODY_MIDDLE_RIGHT + bay, HopperLayout.BODY_TOP, right_width, height
		)
	)


# The body art is at twice its size, so a slice reads its source pixels at half.
func _paint_slice(canvas: CanvasItem, start: float, width: float, target: Rect2) -> void:
	canvas.draw_texture_rect_region(
		_body_texture,
		target,
		Rect2(start * ART_SCALE, 0.0, width * ART_SCALE, HopperLayout.BODY_HEIGHT * ART_SCALE)
	)


func _paint_tube(
	canvas: CanvasItem, layout: HopperLayout, tube: int, loaded: Array[String], visible_count: int
) -> void:
	var centre_x: float = layout.tube_centre_x(tube)
	var top_y: float = layout.tube_top_y()

	_centred(canvas, _tube_texture, centre_x, top_y)

	for slot in layout.balls_per_tube:
		var index: int = tube * layout.balls_per_tube + slot

		if index < visible_count:
			_paint_ball(canvas, loaded[index], layout.ball_centre(tube, slot))

	var rim_half_height: float = _tube_rim_texture.get_size().y / ART_SCALE

	_centred(canvas, _tube_rim_texture, centre_x, top_y - rim_half_height * 0.5)


func _centred(canvas: CanvasItem, texture: Texture2D, centre_x: float, top_y: float) -> void:
	var size: Vector2 = texture.get_size() / ART_SCALE

	canvas.draw_texture_rect(texture, Rect2(Vector2(centre_x - size.x * 0.5, top_y), size), false)


func _paint_ball(canvas: CanvasItem, ball_key: String, centre: Vector2) -> void:
	var art: Texture2D = BallSlot.icon_for(ball_key)

	if art == null:
		canvas.draw_circle(centre, HopperLayout.BALL_RADIUS, _loaded_ball_colour)

		return

	var extent := Vector2.ONE * HopperLayout.BALL_RADIUS

	canvas.draw_texture_rect(art, Rect2(centre - extent, extent * 2.0), false)
