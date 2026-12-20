## Snaps a Control's size and position to whole pixels of the viewport's final screen.

class_name ScreenPixelSnap
extends RefCounted

## How far a screen size may sit above a whole number of pixels and still count as it.
const SCALE_TOLERANCE := 0.01

## The smallest screen scale used, keeping a collapsed transform above zero.
const MIN_SCREEN_SCALE := 0.01


## [param local_size] rounded up to whole screen pixels at [param screen_scale].
static func snapped_size(local_size: Vector2, screen_scale: float) -> Vector2:
	var effective_scale := maxf(screen_scale, MIN_SCREEN_SCALE)
	var screen_size := local_size * effective_scale - Vector2.ONE * SCALE_TOLERANCE

	return screen_size.ceil() / effective_scale


## Local movement snapping [param screen_position] to a whole screen pixel under [param to_screen].
static func position_offset(to_screen: Transform2D, screen_position: Vector2) -> Vector2:
	var screen_remainder := screen_position.round() - screen_position

	return to_screen.affine_inverse().basis_xform(screen_remainder)


## The transform from [param control]'s canvas space to the viewport's final screen pixels.
static func to_screen(control: Control) -> Transform2D:
	return control.get_viewport().get_final_transform() * control.get_global_transform_with_canvas()


## The horizontal screen scale of [param control], clamped above zero.
static func screen_scale(control: Control) -> float:
	return maxf(to_screen(control).get_scale().x, MIN_SCREEN_SCALE)


## The position for [param control] that lands [param target_position] on a whole screen pixel.
static func snapped_position(control: Control, target_position: Vector2) -> Vector2:
	var screen_transform := to_screen(control)
	var screen_target := (
		screen_transform.origin + screen_transform.basis_xform(target_position - control.position)
	)

	return target_position + position_offset(screen_transform, screen_target)


## Rounds [param control]'s size up to whole screen pixels in place.
static func snap_size(control: Control) -> void:
	control.size = snapped_size(control.size, screen_scale(control))


## Moves [param control] so its origin lands on a whole screen pixel.
static func snap_position(control: Control) -> void:
	control.position = snapped_position(control, control.position)
