## Takes balls released in the venue.

class_name VenueDropTarget
extends DropTarget


## Accepts a release inside the venue that has clear space.
func can_accept(item: HeldBall, world_position: Vector2, _screen_position: Vector2) -> bool:
	if not contains_point(world_position):
		return false

	return _projection_clear(world_position, item.collision_shape())


## Discards a temporary ball and releases any other ball into the venue.
func accept(item: HeldBall, world_position: Vector2, gesture_velocity: Vector2) -> bool:
	if item.is_temporary():
		item.discard()
	else:
		item.release_at_rest(world_position, gesture_velocity)

	return true
