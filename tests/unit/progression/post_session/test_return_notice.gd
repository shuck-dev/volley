extends GutTest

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


func test_feeder_line_says_how_many_balls_are_left(
	row: Dictionary = use_parameters(feeder_line_cases)
) -> void:
	assert_eq(ReturnNotice.describe_feeder(row.ball_count), row.expected)
