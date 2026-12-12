extends GutTest

const NOTCH_WEIGHTS: Array[float] = [1.0, 5.0 / 6.0, 4.0 / 6.0, 3.0 / 6.0, 2.0 / 6.0, 1.0 / 6.0]

var _knob: Knob


func before_each() -> void:
	_knob = autofree(Knob.new())
	_knob.highest_notch = NOTCH_WEIGHTS.size()
	_knob.notch_weights = NOTCH_WEIGHTS


func test_a_weight_on_a_notch_picks_that_notch() -> void:
	assert_eq(_knob.nearest_notch(2.0 / 6.0), 5)


func test_a_weight_just_off_the_last_notch_still_picks_it() -> void:
	assert_eq(_knob.nearest_notch(0.2), 6)


func test_a_weight_in_the_gap_before_the_sweep_picks_the_nearest_end() -> void:
	assert_eq(_knob.nearest_notch(0.0), 6)
