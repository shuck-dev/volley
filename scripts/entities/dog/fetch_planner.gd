## Picks which floor ball the fetcher dog goes for, and how many it takes in one trip.

class_name FetchPlanner
extends RefCounted


## True for a ball in [constant Ball.OUT_REST] that is not temporary.
static func is_fetchable(play_state: Ball.PlayState, is_temporary: bool) -> bool:
	return not is_temporary and play_state == Ball.PlayState.OUT_REST


## Whether a ball at [param ball_x] is within [param clearance] of the stack at [param stack_x].
static func is_on_stack(ball_x: float, stack_x: float, clearance: float) -> bool:
	return absf(ball_x - stack_x) < clearance


## The index of the ball nearest [param from_x] along the floor, or -1 when none is fetchable.
static func nearest_fetchable(
	from_x: float, ball_positions: Array[Vector2], drop_off: Vector2, clearance: float
) -> int:
	var nearest_index: int = -1
	var nearest_distance: float = INF

	for index in ball_positions.size():
		var ball_position: Vector2 = ball_positions[index]

		if is_on_stack(ball_position.x, drop_off.x, clearance):
			continue

		var distance: float = absf(ball_position.x - from_x)

		if distance < nearest_distance:
			nearest_index = index
			nearest_distance = distance

	return nearest_index


## Whether a dog waiting at an unsettled ball holds its spot while it strays within [param slack].
static func holds_still(is_waiting: bool, is_loose: bool, stray: float, slack: float) -> bool:
	return is_waiting and not is_loose and stray <= slack


## How many balls one trip carries, limited by the feeder's room unless the feeder has no room.
static func trip_size(capacity: int, feeder_room: int) -> int:
	return mini(capacity, feeder_room) if feeder_room > 0 else capacity
