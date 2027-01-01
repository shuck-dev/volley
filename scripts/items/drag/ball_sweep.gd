## Finds the balls a moving cursor reaches, for the hand to pick up.

class_name BallSweep
extends RefCounted

# Instance ids of balls the sweep skips until the cursor leaves them.
var _balls_under_cursor: Array[int] = []

var _last_position: Vector2


## Starts the next sweep from [param cursor_position], skipping the balls already under it.
func start_from(cursor_position: Vector2) -> void:
	_last_position = cursor_position
	_balls_under_cursor.clear()

	for ball: Ball in _touched(cursor_position, cursor_position):
		_balls_under_cursor.append(ball.get_instance_id())


## The balls newly reached on the way to [param cursor_position], nearest the start first.
func reached(cursor_position: Vector2) -> Array[Ball]:
	var balls: Array[Ball] = _touched(_last_position, cursor_position).filter(
		func(ball: Ball) -> bool: return not _balls_under_cursor.has(ball.get_instance_id())
	)

	balls.sort_custom(
		func(first: Ball, second: Ball) -> bool:
			return (
				first.global_position.distance_squared_to(_last_position)
				< second.global_position.distance_squared_to(_last_position)
			)
	)

	return balls


# Tests the whole path, so a fast cursor misses no ball.
func _touched(from: Vector2, to: Vector2) -> Array[Ball]:
	return BallTracker.get_balls().filter(
		func(ball: Ball) -> bool:
			return ball.grab_area != null and ball.grab_area.is_crossed_by(from, to)
	)
