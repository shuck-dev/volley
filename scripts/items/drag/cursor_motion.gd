## Remembers where the cursor has just been, to tell how fast a ball leaves the hand.

class_name CursorMotion
extends RefCounted

const SAMPLE_WINDOW_SECONDS: float = 0.08


## Where the cursor was at one moment.
class CursorSample:
	var time: float
	var position: Vector2

	func _init(sample_time: float, sample_position: Vector2) -> void:
		time = sample_time
		position = sample_position


var _samples: Array[CursorSample] = []


## Forgets every position.
func clear() -> void:
	_samples.clear()


## Records the cursor at [param position] and drops samples older than the window.
func track(position: Vector2, elapsed_seconds: float) -> void:
	_samples.append(CursorSample.new(elapsed_seconds, position))

	while _samples.size() > 1 and elapsed_seconds - _samples[0].time > SAMPLE_WINDOW_SECONDS:
		_samples.remove_at(0)


## The last position recorded, or [param fallback] when there is none.
func last_position(fallback: Vector2) -> Vector2:
	return fallback if _samples.is_empty() else _samples[-1].position


## The cursor's speed and direction over the window, zero when it is still.
func velocity() -> Vector2:
	if _samples.size() < 2:
		return Vector2.ZERO

	var time_delta: float = _samples[-1].time - _samples[0].time

	if time_delta <= 0.0:
		return Vector2.ZERO

	var average: Vector2 = (_samples[-1].position - _samples[0].position) / time_delta

	return Vector2.ZERO if average.length() < 1.0 else average
