## Serves the feeder's loaded balls on its dial's interval, on data alone, while the game is closed.

class_name PostSessionFeeder
extends RefCounted

## How many of the loaded balls have been served.
var served_count := 0

var _loaded: Array[BallRally]
var _interval_seconds: float
var _due_seconds: float
var _extra_balls: float


func _init(
	loaded: Array[BallRally], interval_seconds: float, due_seconds: float, extra_balls: float
) -> void:
	_loaded = loaded
	_interval_seconds = interval_seconds
	_due_seconds = due_seconds
	_extra_balls = extra_balls


## Whether every loaded ball has been served.
func is_empty() -> bool:
	return served_count >= _loaded.size()


## When the next ball is served, or [constant @GDScript.INF] while empty or Sam is at capacity.
func next_serve_seconds(now: float, balls_in_play: int) -> float:
	if is_empty() or LevitationCapacity.is_full_at(balls_in_play, _extra_balls):
		return INF

	return maxf(now, _due_seconds)


## Takes the next loaded ball at [param now] and restarts the countdown.
func serve(now: float) -> BallRally:
	var rally: BallRally = _loaded[served_count]

	served_count += 1
	_due_seconds = now + _interval_seconds

	return rally
