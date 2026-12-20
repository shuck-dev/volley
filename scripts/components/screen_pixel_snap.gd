## Snaps a Control's size and position to whole pixels of the viewport's final screen.

class_name ScreenPixelSnap
extends RefCounted

## How far a screen size may sit above a whole number of pixels and still count as it.
const SCALE_TOLERANCE := 0.01

## The smallest screen scale used, keeping a collapsed transform above zero.
const MIN_SCREEN_SCALE := 0.01


## [param local_size] rounded up to whole screen pixels at [param viewport_scale].
static func snapped_size(local_size: Vector2, viewport_scale: float) -> Vector2:
	var effective_scale := maxf(viewport_scale, MIN_SCREEN_SCALE)
	var screen_size := local_size * effective_scale - Vector2.ONE * SCALE_TOLERANCE

	return screen_size.ceil() / effective_scale


## Local-space offset that lands [param screen_position] on a whole pixel, zero if singular.
static func position_offset(screen_transform: Transform2D, screen_position: Vector2) -> Vector2:
	if is_zero_approx(screen_transform.determinant()):
		return Vector2.ZERO

	var screen_remainder := screen_position.round() - screen_position

	return screen_transform.affine_inverse().basis_xform(screen_remainder)


## The transform from [param control]'s local space to the viewport's final screen pixels.
static func to_screen(control: Control) -> Transform2D:
	return control.get_viewport().get_final_transform() * control.get_global_transform_with_canvas()


## The horizontal screen scale of [param control], clamped above zero.
static func screen_scale(control: Control) -> float:
	return maxf(to_screen(control).get_scale().x, MIN_SCREEN_SCALE)


## Parent-local [param target_position] nudged to whole screen pixels, exact with identity basis.
static func snapped_target(
	screen_transform: Transform2D, control_position: Vector2, target_position: Vector2
) -> Vector2:
	var screen_target := (
		screen_transform.origin + screen_transform.basis_xform(target_position - control_position)
	)

	return target_position + position_offset(screen_transform, screen_target)


## Snaps parent-local [param target_position] to a screen pixel, exact with identity basis.
static func snapped_position(control: Control, target_position: Vector2) -> Vector2:
	return snapped_target(to_screen(control), control.position, target_position)


## Rounds [param control]'s size up to whole screen pixels in place.
static func snap_size(control: Control) -> void:
	control.size = snapped_size(control.size, screen_scale(control))


## Moves [param control] so its origin lands on a whole screen pixel.
static func snap_position(control: Control) -> void:
	control.position = snapped_position(control, control.position)
