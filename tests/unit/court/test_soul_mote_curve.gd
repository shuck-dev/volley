extends GutTest

const START := Vector2(0.0, 0.0)
const CONTROL := Vector2(100.0, 200.0)
const END := Vector2(400.0, 0.0)


func test_curve_starts_at_start_and_ends_at_end() -> void:
	var curve := SoulMoteCurve.new(START, CONTROL, END)

	assert_eq(curve.point_at(0.0), START)
	assert_eq(curve.point_at(1.0), END)


func test_curve_weights_points_by_progress_midway() -> void:
	var expected := 0.125 * START + 0.75 * CONTROL + 0.125 * END

	assert_almost_eq(
		SoulMoteCurve.new(START, CONTROL, END).point_at(0.5), expected, Vector2(0.001, 0.001)
	)


func test_length_estimate_matches_distance_when_curve_is_straight() -> void:
	var curve := SoulMoteCurve.new(START, START.lerp(END, 0.5), END)

	assert_almost_eq(curve.length_estimate(), 400.0, 0.001)


func test_ending_at_keeps_start_and_control_and_moves_end() -> void:
	var moved := SoulMoteCurve.new(START, CONTROL, END).ending_at(Vector2(50.0, 60.0))

	assert_eq(moved.start, START)
	assert_eq(moved.control, CONTROL)
	assert_eq(moved.end, Vector2(50.0, 60.0))


func test_homing_is_zero_while_the_flight_drifts() -> void:
	assert_eq(SoulMoteCurve.homing_at(0.0, 0.8), 0.0)
	assert_eq(SoulMoteCurve.homing_at(0.8, 0.8), 0.0)


func test_homing_eases_to_half_midway_through_the_homing_leg() -> void:
	assert_almost_eq(SoulMoteCurve.homing_at(0.9, 0.8), 0.5, 0.001)


func test_homing_is_complete_on_arrival() -> void:
	assert_eq(SoulMoteCurve.homing_at(1.0, 0.8), 1.0)


func test_homing_with_no_drift_leg_does_not_divide_by_zero() -> void:
	assert_eq(SoulMoteCurve.homing_at(1.0, 1.0), 1.0)
	assert_eq(SoulMoteCurve.homing_at(0.5, 1.0), 0.0)
