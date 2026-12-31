## Takes balls released in the venue.

class_name VenueDropTarget
extends DropTarget


## Accepts a release inside the venue that has clear space.
func can_accept(item: HeldBall, world_position: Vector2, _screen_position: Vector2) -> bool:
	if not contains_point(world_position):
		return false

	return _projection_clear(world_position, item.collision_shape())


## Frees a temporary ball, which is unowned and cannot rest, and lets any other ball go at rest.
func accept(item: HeldBall, world_position: Vector2, gesture_velocity: Vector2) -> bool:
	if item.is_temporary():
		item.discard()
	else:
		item.release_at_rest(world_position, gesture_velocity)

	return true
