## Picks which floor ball the fetcher dog goes for, and how many it takes in one trip.

class_name FetchPlanner
extends RefCounted


## The index of the ball nearest `from_x` along the floor, or -1 when none is fetchable.
static func nearest_fetchable(
	from_x: float, ball_positions: Array[Vector2], drop_off: Vector2, clearance: float
) -> int:
	var nearest_index: int = -1
	var nearest_distance: float = INF

	for index in ball_positions.size():
		var ball_position: Vector2 = ball_positions[index]

		if absf(ball_position.x - drop_off.x) < clearance:
			continue

		var distance: float = absf(ball_position.x - from_x)

		if distance < nearest_distance:
			nearest_index = index
			nearest_distance = distance

	return nearest_index


## Whether a dog waiting at an unsettled ball keeps its spot while the ball strays within `slack`.
## A falling ball drifts, so holding still stops the dog flicking between running and waiting.
static func holds_still(is_waiting: bool, is_loose: bool, stray: float, slack: float) -> bool:
	return is_waiting and not is_loose and stray <= slack


## How many balls one trip takes: `capacity`, held to `feeder_room` while the feeder has room.
static func trip_size(capacity: int, feeder_room: int) -> int:
	return mini(capacity, feeder_room) if feeder_room > 0 else capacity
