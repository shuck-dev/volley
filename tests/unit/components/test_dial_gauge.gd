extends GutTest

const MARKS: Array[float] = [1.0, 10.0, 20.0, 30.0, 45.0, 60.0]


func test_zero_sits_at_the_start_of_the_sweep() -> void:
	assert_eq(DialGauge.scale_weight(0.0, MARKS), 0.0)


func test_each_mark_sits_an_equal_step_along_the_sweep() -> void:
	for index in MARKS.size():
		var expected: float = float(index + 1) / MARKS.size()

		assert_almost_eq(DialGauge.scale_weight(MARKS[index], MARKS), expected, 0.0001)


func test_a_value_between_marks_sits_in_proportion_between_them() -> void:
	var halfway_from_45_to_60: float = 5.5 / MARKS.size()

	assert_almost_eq(DialGauge.scale_weight(52.5, MARKS), halfway_from_45_to_60, 0.0001)


func test_a_value_past_the_top_mark_rests_at_the_end_of_the_sweep() -> void:
	assert_eq(DialGauge.scale_weight(90.0, MARKS), 1.0)


func test_a_negative_value_rests_at_the_start_of_the_sweep() -> void:
	assert_eq(DialGauge.scale_weight(-3.0, MARKS), 0.0)


func test_an_angle_on_the_sweep_maps_back_to_its_weight() -> void:
	var weight: float = 0.3

	assert_almost_eq(DialGauge.sweep_weight_at(DialGauge.sweep_angle(weight)), weight, 0.0001)


func test_an_angle_just_past_the_sweep_end_goes_to_the_end() -> void:
	assert_eq(DialGauge.sweep_weight_at(DialGauge.sweep_angle(1.0) + 0.1), 1.0)


func test_an_angle_just_before_the_sweep_start_goes_to_the_start() -> void:
	assert_eq(DialGauge.sweep_weight_at(DialGauge.sweep_angle(0.0) - 0.1), 0.0)
