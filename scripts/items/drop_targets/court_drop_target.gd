class_name CourtDropTarget
extends DropTarget


func can_accept(item: HeldBall, world_position: Vector2, _screen_position: Vector2) -> bool:
	if not contains_point(world_position):
		return false

	# A refused throw falls to the venue floor, so a full Sam never takes another ball of his.
	if not item.is_temporary() and not SamRoom.has_room(0):
		return false

	return _projection_clear(world_position, item.collision_shape())


func accept(item: HeldBall, world_position: Vector2, gesture_velocity: Vector2) -> bool:
	item.put_into_play(world_position, gesture_velocity)

	return true
