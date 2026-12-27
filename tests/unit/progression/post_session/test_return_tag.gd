extends GutTest

var soul_line_cases: Array = (
	ParameterFactory
	. named_parameters(
		["soul", "expected"],
		[
			[300, "+300 soul while you were away"],
			[1240, "+1,240 soul while you were away"],
			[1234567, "+1,234,567 soul while you were away"],
		]
	)
)

var feeder_line_cases: Array = (
	ParameterFactory
	. named_parameters(
		["ball_count", "expected"],
		[
			[3, "3 balls left in the feeder"],
			[1, "1 ball left in the feeder"],
			[0, "The feeder is empty"],
		]
	)
)


func test_soul_line_separates_thousands(row: Dictionary = use_parameters(soul_line_cases)) -> void:
	assert_eq(ReturnTag.describe_soul(row.soul), row.expected)


func test_feeder_line_says_how_many_balls_are_left(
	row: Dictionary = use_parameters(feeder_line_cases)
) -> void:
	assert_eq(ReturnTag.describe_feeder(row.ball_count), row.expected)
