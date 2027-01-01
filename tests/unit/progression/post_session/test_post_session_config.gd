extends GutTest

const LOADED_COUNT := 3

var _config: PostSessionConfig


func before_each() -> void:
	_config = PostSessionConfig.new()
	_config.autoplay_seconds = 100.0
	_config.loaded_ball_seconds = 50.0
	_config.shortest_paid_break_seconds = 30.0


func test_break_is_paid_from_shortest_paid_length() -> void:
	assert_true(_config.is_paid_break(30.0))


func test_break_is_not_paid_when_shorter_than_shortest_paid_length() -> void:
	assert_false(_config.is_paid_break(29.0))


func test_paid_time_grows_with_each_loaded_ball() -> void:
	assert_eq(_config.longest_paid_seconds(0), 100.0)
	assert_eq(_config.longest_paid_seconds(LOADED_COUNT), 250.0)


func test_feeder_uses_no_ball_when_autoplay_covers_absence() -> void:
	assert_eq(_config.count_used(100.0, LOADED_COUNT), 0)


func test_feeder_uses_ball_for_each_stretch_started_after_autoplay() -> void:
	assert_eq(_config.count_used(175.0, LOADED_COUNT), 2)


func test_feeder_uses_only_loaded_balls_when_absence_outlasts_them() -> void:
	assert_eq(_config.count_used(10000.0, LOADED_COUNT), LOADED_COUNT)
