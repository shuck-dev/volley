extends GutTest

const HALF_LIFE := 600.0
const SECONDS_PER_MISS := 100.0
const ONE_BALL := 1

var _miss_record: MissRecord


func before_each() -> void:
	_miss_record = MissRecord.new()
	_miss_record.record_time(ONE_BALL, SECONDS_PER_MISS, HALF_LIFE)
	_miss_record.record_miss(ONE_BALL)


func test_predicts_loaded_ball_used_for_each_miss() -> void:
	var prediction := AbsencePrediction.new(_miss_record, 250.0, ONE_BALL, 5)

	assert_eq(prediction.loaded_used, 2)
	assert_eq(prediction.misses, 2)
	assert_eq(prediction.seconds_played, 250.0)


func test_predicts_play_stops_when_last_ball_is_missed() -> void:
	var prediction := AbsencePrediction.new(_miss_record, 1000.0, ONE_BALL, 2)

	assert_eq(prediction.loaded_used, 2)
	assert_eq(prediction.misses, 3)
	assert_eq(prediction.seconds_played, 300.0)


func test_predicts_each_miss_at_rate_for_balls_still_in_play() -> void:
	var two_balls := 2

	_miss_record.record_time(two_balls, 50.0, HALF_LIFE)
	_miss_record.record_miss(two_balls)

	var prediction := AbsencePrediction.new(_miss_record, 1000.0, two_balls, 0)

	# The first miss comes after 50 seconds with two in play, the last after 100 more with one.
	assert_eq(prediction.seconds_played, 150.0)


func test_predicts_whole_absence_played_when_no_miss_is_known() -> void:
	var prediction := AbsencePrediction.new(MissRecord.new(), 1000.0, ONE_BALL, 2)

	assert_eq(prediction.loaded_used, 0)
	assert_eq(prediction.seconds_played, 1000.0)


func test_predicts_feeder_serves_first_when_no_ball_is_in_play() -> void:
	var prediction := AbsencePrediction.new(_miss_record, 50.0, 0, 2)

	assert_eq(prediction.loaded_used, 1)
	assert_eq(prediction.seconds_played, 50.0)


func test_predicts_no_play_when_no_ball_is_in_play_or_loaded() -> void:
	var prediction := AbsencePrediction.new(_miss_record, 1000.0, 0, 0)

	assert_eq(prediction.seconds_played, 0.0)
