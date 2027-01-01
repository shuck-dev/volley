## Works out where each ball is while the hand juggles them in a loop.

class_name HandJuggle
extends RefCounted

var _beat_seconds: float
var _width: float
var _gravity: float


## Takes the seconds between throws, the loop's width in pixels and the pull on a thrown ball.
func _init(beat_seconds: float, width: float, gravity: float) -> void:
	_beat_seconds = beat_seconds
	_width = width
	_gravity = gravity


## Where the ball at [param index] of [param count] is from the hand after [param elapsed] seconds.
func offset_at(index: int, count: int, elapsed: float) -> Vector2:
	var beats_since_throw: float = fposmod(elapsed / _beat_seconds + index, count)

	# The hand carries one ball back to the throwing side while every other ball is in the air.
	var beats_in_flight: float = count - 1.0

	if beats_since_throw >= beats_in_flight:
		var carried: float = beats_since_throw - beats_in_flight

		return Vector2(lerpf(-_width / 2.0, _width / 2.0, carried), 0.0)

	var flight_seconds: float = beats_in_flight * _beat_seconds
	var seconds_since_throw: float = beats_since_throw * _beat_seconds
	var flown: float = beats_since_throw / beats_in_flight

	# A throw that lands on its beat under gravity, so more balls mean a higher loop.
	var seconds_left: float = flight_seconds - seconds_since_throw
	var height: float = 0.5 * _gravity * seconds_since_throw * seconds_left

	return Vector2(lerpf(_width / 2.0, -_width / 2.0, flown), -height)
