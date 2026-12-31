## Counts the hits in the current rally.

class_name VolleyStreakTracker
extends RefCounted

signal volley_count_changed(count: int)

var count := 0

var _best_before_rally: int


func _init(personal_best: int) -> void:
	_best_before_rally = personal_best


## True once the rally is longer than the best it started with.
func has_beaten_best() -> bool:
	return count > _best_before_rally


## Adds a hit to the streak and emits the new count.
func record_hit() -> void:
	count += 1

	volley_count_changed.emit(count)


## Resets the streak to zero and emits it, keeping the rally's length as a best to beat.
func end_rally() -> void:
	_best_before_rally = maxi(_best_before_rally, count)
	count = 0

	volley_count_changed.emit(count)
