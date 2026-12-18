extends GutTest

const START := Vector2(0.0, 0.0)
const CONTROL := Vector2(100.0, 200.0)
const END := Vector2(400.0, 0.0)


func test_curve_starts_at_start_and_ends_at_end() -> void:
	assert_eq(SoulMoteCurve.point_at(START, CONTROL, END, 0.0), START)
	assert_eq(SoulMoteCurve.point_at(START, CONTROL, END, 1.0), END)


func test_curve_weights_points_by_progress_midway() -> void:
	var expected := 0.125 * START + 0.75 * CONTROL + 0.125 * END

	assert_almost_eq(
		SoulMoteCurve.point_at(START, CONTROL, END, 0.5), expected, Vector2(0.001, 0.001)
	)


func test_length_estimate_matches_distance_when_curve_is_straight() -> void:
	var midpoint := START.lerp(END, 0.5)

	assert_almost_eq(SoulMoteCurve.length_estimate(START, midpoint, END), 400.0, 0.001)
