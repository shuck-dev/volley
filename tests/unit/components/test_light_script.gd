extends GutTest

# An L-shaped stroke 20 long: 10 along, then 10 down.
const ELBOW := [Vector2(0.0, 0.0), Vector2(10.0, 0.0), Vector2(10.0, 10.0)]

var written_part_cases: Array = (
	ParameterFactory
	. named_parameters(
		["progress", "expected"],
		[
			[0.25, [Vector2(0.0, 0.0), Vector2(5.0, 0.0)]],  # partway along the first segment
			[0.75, [Vector2(0.0, 0.0), Vector2(10.0, 0.0), Vector2(10.0, 5.0)]],  # round the corner
			[1.0, ELBOW],  # finished
			[0.0, []],  # not yet started
			[1.5, ELBOW],  # past the end holds the whole stroke
			[-0.5, []],  # before the start writes nothing
		]
	)
)

var changed_digits_cases: Array = (
	ParameterFactory
	. named_parameters(
		["old_value", "new_value", "expected"],
		[
			[120, 121, [2]],  # last digit only
			[99, 100, [0, 1, 2]],  # carry into a new digit
			[100, 99, [0, 1]],  # losing a digit rewrites every digit
			[109, 119, [1]],  # a middle digit
			[5, 5, []],  # unchanged
			[0, 7, [0]],  # single digit
		]
	)
)


func test_smooth_passes_through_each_point() -> void:
	var points := PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(2.0, 1.0)])

	var curve: PackedVector2Array = LightScript.smooth(points, 4)

	assert_eq(curve.size(), 9)
	assert_eq(curve[0], points[0])
	assert_almost_eq(
		curve[2], Vector2(0.4375, -0.0625), Vector2(0.001, 0.001), "bends, not a straight lerp"
	)
	assert_almost_eq(curve[4], points[1], Vector2(0.001, 0.001))
	assert_eq(curve[8], points[2])


func test_smooth_leaves_a_two_point_stroke_as_it_is() -> void:
	var points := PackedVector2Array([Vector2(0.0, 0.0), Vector2(3.0, 4.0)])

	assert_eq(LightScript.smooth(points, 4), points)


func test_written_part(row = use_parameters(written_part_cases)) -> void:
	var written: PackedVector2Array = LightScript.written_part(
		PackedVector2Array(ELBOW), row.progress
	)

	assert_eq(written, PackedVector2Array(row.expected))


func test_changed_digits(row = use_parameters(changed_digits_cases)) -> void:
	assert_eq(LightScript.changed_digits(row.old_value, row.new_value), row.expected)


func test_every_digit_is_a_stroke_inside_its_box() -> void:
	var box := Rect2(Vector2.ZERO, LightScript.GLYPH_BOX)

	for digit in 10:
		var stroke: PackedVector2Array = LightScript.digit_stroke(digit)

		assert_gt(stroke.size(), 1, "digit %d has a stroke to write" % digit)

		for point in stroke:
			assert_true(box.has_point(point), "digit %d stays inside its box" % digit)
