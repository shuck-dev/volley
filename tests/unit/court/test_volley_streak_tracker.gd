extends GutTest

const VolleyStreakTrackerScript: GDScript = preload("res://scripts/court/volley_streak_tracker.gd")

const PERSONAL_BEST: int = 2

var _tracker: VolleyStreakTracker


func before_each() -> void:
	_tracker = VolleyStreakTrackerScript.new(PERSONAL_BEST)


func test_streak_survives_miss_when_ball_is_still_in_play() -> void:
	_tracker.record_hit()
	_tracker.record_hit()
	watch_signals(_tracker)

	_tracker.end_rally_unless_ball_in_play(true)

	assert_eq(_tracker.count, 2, "streak survives a miss while another ball is still in play")
	assert_signal_not_emitted(_tracker, "volley_count_changed")


func test_streak_resets_to_zero_when_miss_leaves_no_ball_in_play() -> void:
	_tracker.record_hit()
	_tracker.record_hit()
	watch_signals(_tracker)

	_tracker.end_rally_unless_ball_in_play(false)

	assert_eq(_tracker.count, 0, "the last ball leaving play resets the streak")
	assert_signal_emitted_with_parameters(_tracker, "volley_count_changed", [0])


func test_rally_one_volley_longer_than_best_beats_best() -> void:
	_rally(PERSONAL_BEST + 1)

	assert_true(_tracker.has_beaten_best())


func test_rally_equal_to_best_does_not_beat_best_when_shorter_rally_came_first() -> void:
	_rally(PERSONAL_BEST - 1)
	_tracker.end_rally_unless_ball_in_play(false)
	_rally(PERSONAL_BEST)

	assert_false(_tracker.has_beaten_best())


func test_rally_equal_to_best_set_by_last_rally_does_not_beat_best() -> void:
	var new_best: int = PERSONAL_BEST + 1

	_rally(new_best)
	_tracker.end_rally_unless_ball_in_play(false)
	_rally(new_best)

	assert_false(_tracker.has_beaten_best())


func _rally(volleys: int) -> void:
	for _volley_index in volleys:
		_tracker.record_hit()
