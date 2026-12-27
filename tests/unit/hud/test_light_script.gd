extends GutTest

# An L-shaped stroke 20 long, 10 along and then 10 down.
const ELBOW := [Vector2(0.0, 0.0), Vector2(10.0, 0.0), Vector2(10.0, 10.0)]


func test_smooth_curves_through_each_point() -> void:
	var points := PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(2.0, 1.0)])

	var curve: PackedVector2Array = LightScript.smooth(points, 2)

	assert_eq(curve.size(), 5)
	assert_eq(curve[0], points[0])
	assert_lt(curve[1].y, 0.0, "bends between points rather than running straight")
	assert_eq(curve[2], points[1])
	assert_eq(curve[4], points[2])


func test_written_part_ends_where_pen_has_reached() -> void:
	var stroke := PackedVector2Array(ELBOW)
	var round_the_corner := PackedVector2Array([ELBOW[0], ELBOW[1], Vector2(10.0, 5.0)])

	assert_eq(LightScript.written_part(stroke, 0.0), PackedVector2Array())
	assert_eq(LightScript.written_part(stroke, 0.75), round_the_corner)
	assert_eq(LightScript.written_part(stroke, 1.0), stroke)


func test_changed_digits_returns_only_digits_that_differ() -> void:
	assert_eq(LightScript.changed_digits(109, 119), [1])


func test_changed_digits_returns_every_digit_when_length_changes() -> void:
	assert_eq(LightScript.changed_digits(99, 100), [0, 1, 2])
	assert_eq(LightScript.changed_digits(100, 99), [0, 1])
