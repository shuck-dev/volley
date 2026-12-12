extends GutTest

const MARKS: Array[float] = [1.0, 10.0, 20.0, 30.0, 45.0, 60.0]


func test_scale_weight_is_at_the_start_of_the_sweep_when_value_is_zero() -> void:
	assert_eq(DialGauge.scale_weight(0.0, MARKS), 0.0)


func test_each_mark_sits_an_equal_step_along_the_sweep() -> void:
	for index in MARKS.size():
		var expected: float = float(index + 1) / MARKS.size()

		assert_almost_eq(DialGauge.scale_weight(MARKS[index], MARKS), expected, 0.0001)


func test_scale_weight_is_in_proportion_between_marks_when_value_is_between_them() -> void:
	var halfway_from_45_to_60: float = 5.5 / MARKS.size()

	assert_almost_eq(DialGauge.scale_weight(52.5, MARKS), halfway_from_45_to_60, 0.0001)


func test_scale_weight_is_at_the_end_of_the_sweep_when_value_is_past_the_top_mark() -> void:
	assert_eq(DialGauge.scale_weight(90.0, MARKS), 1.0)


func test_scale_weight_is_at_the_start_of_the_sweep_when_value_is_negative() -> void:
	assert_eq(DialGauge.scale_weight(-3.0, MARKS), 0.0)
