extends GutTest

const VolleyStreakTrackerScript: GDScript = preload("res://scripts/court/volley_streak_tracker.gd")

const PERSONAL_BEST: int = 2

var _tracker: VolleyStreakTracker


func before_each() -> void:
	_tracker = VolleyStreakTrackerScript.new(PERSONAL_BEST)


func test_streak_resets_to_zero_when_rally_ends() -> void:
	_tracker.record_hit()
	_tracker.record_hit()
	watch_signals(_tracker)

	_tracker.end_rally()

	assert_eq(_tracker.count, 0, "the ended rally leaves no streak")
	assert_signal_emitted_with_parameters(_tracker, "volley_count_changed", [0])


func test_rally_one_volley_longer_than_best_beats_best() -> void:
	_rally(PERSONAL_BEST + 1)

	assert_true(_tracker.has_beaten_best())


func test_rally_equal_to_best_does_not_beat_best_when_shorter_rally_came_first() -> void:
	_rally(PERSONAL_BEST - 1)
	_tracker.end_rally()
	_rally(PERSONAL_BEST)

	assert_false(_tracker.has_beaten_best())


func test_rally_equal_to_best_set_by_last_rally_does_not_beat_best() -> void:
	var new_best: int = PERSONAL_BEST + 1

	_rally(new_best)
	_tracker.end_rally()
	_rally(new_best)

	assert_false(_tracker.has_beaten_best())


func _rally(volleys: int) -> void:
	for _volley_index in volleys:
		_tracker.record_hit()
