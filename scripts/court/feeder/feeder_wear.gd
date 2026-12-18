## The wear the knob puts on a feeder, which breaks it when run flat out or turned too fast.

class_name FeederWear
extends RefCounted

var _seconds_to_break: float
var _quick_turns_to_break: int
var _quick_turn_window_seconds: float
var _seconds_at_full_speed: float = 0.0
var _recent_turn_times: Array[float] = []


func _init(
	seconds_to_break: float, quick_turns_to_break: int, quick_turn_window_seconds: float
) -> void:
	_seconds_to_break = seconds_to_break
	_quick_turns_to_break = quick_turns_to_break
	_quick_turn_window_seconds = quick_turn_window_seconds


## How many notches the knob turns to, every one until it first breaks and then one more per repair.
static func unlocked_notches(has_broken: bool, repair_level: int, notch_count: int) -> int:
	if not has_broken:
		return notch_count

	return clampi(1 + repair_level, 1, notch_count)


## Runs for [param delta] seconds, returning whether full speed has run long enough to break.
func run_for(delta: float, is_at_full_speed: bool) -> bool:
	if not is_at_full_speed:
		_seconds_at_full_speed = 0.0

		return false

	_seconds_at_full_speed += delta

	return _seconds_at_full_speed >= _seconds_to_break


## Counts a knob turn at [param now_seconds], returning whether turns came fast enough to break it.
func record_turn(now_seconds: float) -> bool:
	while (
		not _recent_turn_times.is_empty()
		and now_seconds - _recent_turn_times[0] >= _quick_turn_window_seconds
	):
		_recent_turn_times.remove_at(0)

	_recent_turn_times.append(now_seconds)

	return _recent_turn_times.size() >= _quick_turns_to_break


## Zeroes the time at full speed and empties the recent turns.
func clear() -> void:
	_seconds_at_full_speed = 0.0
	_recent_turn_times.clear()
