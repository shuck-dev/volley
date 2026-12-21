## Sizes a feeder's hit shapes and body-end markers to a hopper layout.

class_name HopperFit
extends RefCounted

var _layout: HopperLayout
var _hopper_grab: GrabArea
var _drop_shape: RectangleShape2D
var _serve_point: Marker2D
var _dial_inset: DialInset
var _starting_drop_width: float


# The scene's shapes are shared resources, so the fit resizes its own copies.
func _init(
	layout: HopperLayout,
	hopper_grab: GrabArea,
	drop_collision: CollisionShape2D,
	serve_point: Marker2D,
	dial_inset: DialInset
) -> void:
	assert(layout != null and hopper_grab != null and drop_collision != null)
	assert(serve_point != null and dial_inset != null)

	_layout = layout
	_hopper_grab = hopper_grab
	_serve_point = serve_point
	_dial_inset = dial_inset

	hopper_grab.collision_shape.shape = hopper_grab.collision_shape.shape.duplicate()
	drop_collision.shape = drop_collision.shape.duplicate()

	_drop_shape = drop_collision.shape as RectangleShape2D
	_starting_drop_width = _drop_shape.size.x


## Resizes the grab and drop shapes and moves the serve mouth and dial cap to the layout now.
func fit() -> void:
	var grab_rect: Rect2 = _layout.grab_rect()
	var grab_rectangle := _hopper_grab.collision_shape.shape as RectangleShape2D

	grab_rectangle.size = grab_rect.size
	_hopper_grab.position = grab_rect.get_center()
	_drop_shape.size.x = maxf(_starting_drop_width, _layout.body_width())

	# The dial cap and the serve mouth are painted on the chassis ends, so they move as it grows.
	_serve_point.position = _layout.serve_mouth()
	_dial_inset.dial_point.position = _layout.dial_cap()
	_dial_inset.follow_marker()
