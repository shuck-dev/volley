class_name VolleyStreakTracker
extends RefCounted

signal volley_count_changed(count: int)

var count := 0


## Adds a hit to the streak and emits the new count.
func record_hit() -> void:
	count += 1

	volley_count_changed.emit(count)


## Resets the streak once a miss leaves no ball in play.
func record_miss(has_ball_in_play: bool) -> void:
	if has_ball_in_play:
		return

	count = 0

	volley_count_changed.emit(count)
