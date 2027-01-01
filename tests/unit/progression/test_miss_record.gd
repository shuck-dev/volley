extends GutTest

const HALF_LIFE := 600.0
const ONE_BALL := 1
const THREE_BALLS := 3

var _record: MissRecord


func before_each() -> void:
	_record = MissRecord.new()


func test_record_keeps_misses_apart_for_each_number_of_balls() -> void:
	_record.record_time(ONE_BALL, 100.0, HALF_LIFE)
	_record.record_time(THREE_BALLS, 100.0, HALF_LIFE)
	_record.record_miss(THREE_BALLS)
	_record.record_miss(THREE_BALLS)

	assert_eq(_record.misses_per_second(ONE_BALL), 0.0)
	assert_eq(_record.misses_per_second(THREE_BALLS), 0.02)


func test_record_favours_recent_play_when_misses_stop() -> void:
	_record.record_time(ONE_BALL, HALF_LIFE, HALF_LIFE)
	_record.record_miss(ONE_BALL)
	_record.record_time(ONE_BALL, HALF_LIFE, HALF_LIFE)

	# The older miss and 600 seconds each count half.
	var weighted_average := 0.5 / (300.0 + 600.0)

	assert_almost_eq(_record.misses_per_second(ONE_BALL), weighted_average, 0.000001)


func test_record_has_no_misses_when_nothing_was_played() -> void:
	assert_eq(_record.misses_per_second(THREE_BALLS), 0.0)


func test_miss_rate_comes_from_nearest_ball_count_when_exact_count_has_no_record() -> void:
	_record.record_time(ONE_BALL, 100.0, HALF_LIFE)
	_record.record_time(THREE_BALLS, 100.0, HALF_LIFE)
	_record.record_miss(THREE_BALLS)

	assert_eq(_record.misses_per_second(5), 0.01)


func test_miss_rate_comes_from_fewer_balls_when_two_counts_are_equally_near() -> void:
	_record.record_time(THREE_BALLS, 100.0, HALF_LIFE)
	_record.record_time(ONE_BALL, 100.0, HALF_LIFE)
	_record.record_miss(ONE_BALL)

	assert_eq(_record.misses_per_second(2), 0.01)


func test_record_survives_save_text() -> void:
	_record.record_time(THREE_BALLS, 100.0, HALF_LIFE)
	_record.record_miss(THREE_BALLS)

	var saved: Dictionary = JSON.parse_string(JSON.stringify(_record.to_save_dict()))
	var restored := MissRecord.new()
	restored.apply_save_dict(saved)

	assert_eq(restored.misses_per_second(THREE_BALLS), 0.01)
