## How often balls are missed, kept apart for each number of balls in play.

class_name MissRecord
extends RefCounted

var _seconds: Dictionary[int, float] = {}
var _misses: Dictionary[int, float] = {}


## Fades what is known for [param ball_count] by half per [param half_life], then counts the time.
func record_time(ball_count: int, elapsed: float, half_life: float) -> void:
	var kept: float = pow(0.5, elapsed / half_life)

	_seconds[ball_count] = _seconds.get(ball_count, 0.0) * kept + elapsed
	_misses[ball_count] = _misses.get(ball_count, 0.0) * kept


## Counts a miss made with [param ball_count] balls in play.
func record_miss(ball_count: int) -> void:
	_misses[ball_count] = _misses.get(ball_count, 0.0) + 1.0


## Misses per second with [param ball_count] balls in play, zero before any such play.
func misses_per_second(ball_count: int) -> float:
	var seconds: float = _seconds.get(ball_count, 0.0)

	if seconds <= 0.0:
		return 0.0

	return _misses.get(ball_count, 0.0) / seconds


## Forgets every measurement.
func clear() -> void:
	_seconds.clear()
	_misses.clear()


## Writes the measurements as plain data.
func to_save_dict() -> Dictionary:
	return {"seconds": _seconds.duplicate(), "misses": _misses.duplicate()}


## Restores the measurements, reading an absent key as nothing recorded.
func apply_save_dict(data: Dictionary) -> void:
	_seconds = _read_counts(SaveSlice.read_dict(data, "seconds"))
	_misses = _read_counts(SaveSlice.read_dict(data, "misses"))


# JSON turns the number of balls into text, so it is read back as a number.
static func _read_counts(saved: Dictionary) -> Dictionary[int, float]:
	var counts: Dictionary[int, float] = {}

	for ball_count: String in saved:
		counts[int(ball_count)] = SaveSlice.read_float(saved, ball_count)

	return counts
