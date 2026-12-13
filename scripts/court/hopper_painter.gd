## Draws the feeder's chassis, tubes, intakes and loaded balls for a hopper layout.

class_name HopperPainter
extends RefCounted

## The chassis art, at twice its drawn size.
var body_texture: Texture2D

## One glass tube of the hopper.
var tube_texture: Texture2D

## The rim that caps each tube.
var tube_rim_texture: Texture2D

## The socket on the deck that one tube drops into.
var intake_texture: Texture2D

## How far the socket rises behind the foot of the tube, in pixels.
var intake_overlap: float = 4.0

## The colour a loaded ball shows in when its kind has no art.
var loaded_ball_colour: Color = Color(0.93, 0.88, 0.74)


func paint(canvas: CanvasItem, layout: HopperLayout, loaded: Array[String], visible: int) -> void:
	_paint_body(canvas, layout)

	for tube in layout.tube_count():
		_paint_tube(canvas, layout, tube, loaded, visible)


func _paint_body(canvas: CanvasItem, layout: HopperLayout) -> void:
	var art: Vector2 = _half_size(body_texture)

	if art == Vector2.ZERO:
		return

	var left: float = layout.body_left()
	var bay: float = layout.body_width() - art.x
	var middle_left: float = HopperLayout.BODY_MIDDLE_LEFT
	var middle_width: float = HopperLayout.BODY_MIDDLE_RIGHT - middle_left
	var right_width: float = art.x - HopperLayout.BODY_MIDDLE_RIGHT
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
		body_texture, target, Rect2(start * 2.0, 0.0, width * 2.0, HopperLayout.BODY_HEIGHT * 2.0)
	)


func _paint_tube(
	canvas: CanvasItem, layout: HopperLayout, tube: int, loaded: Array[String], visible: int
) -> void:
	var centre_x: float = layout.tube_centre_x(tube)
	var top_y: float = layout.tube_top_y()

	_centred(canvas, tube_texture, centre_x, top_y)

	# The socket draws over the glass foot, so the tube reads as dropped into the deck.
	_centred(canvas, intake_texture, centre_x, top_y + _half_size(tube_texture).y - intake_overlap)

	for slot in layout.balls_per_tube:
		var index: int = tube * layout.balls_per_tube + slot

		if index < visible:
			_paint_ball(canvas, loaded[index], layout.ball_centre(tube, slot))

	var rim_height: float = _half_size(tube_rim_texture).y

	_centred(canvas, tube_rim_texture, centre_x, top_y - rim_height * 0.5)


func _centred(canvas: CanvasItem, texture: Texture2D, centre_x: float, top_y: float) -> void:
	var size: Vector2 = _half_size(texture)

	if size == Vector2.ZERO:
		return

	canvas.draw_texture_rect(texture, Rect2(Vector2(centre_x - size.x * 0.5, top_y), size), false)


func _paint_ball(canvas: CanvasItem, ball_key: String, centre: Vector2) -> void:
	var art: Texture2D = BallSlot.icon_for(ball_key)

	if art == null:
		canvas.draw_circle(centre, HopperLayout.BALL_RADIUS, loaded_ball_colour)

		return

	var extent := Vector2.ONE * HopperLayout.BALL_RADIUS

	canvas.draw_texture_rect(art, Rect2(centre - extent, extent * 2.0), false)


# CI checks out without the LFS art, so a missing texture draws nothing.
func _half_size(texture: Texture2D) -> Vector2:
	if texture == null:
		return Vector2.ZERO

	return texture.get_size() * 0.5
