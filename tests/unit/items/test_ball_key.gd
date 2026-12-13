extends GutTest

var is_instance_cases: Array = (
	ParameterFactory
	. named_parameters(
		["item_type", "key", "expected"],
		[
			["ball", "ball_1", true],
			["ball", "ball_42", true],
			["ball", "ball", false],
			["ball", "ball_", false],
			["ball", "ball_x", false],
			["ball", "ball_1x", false],
			["ball", "ball_1_2", false],
			["ball", "xball_1", false],
			["ball", "ball_alpha_1", false],
			["ball", "", false],
			["ball_alpha", "ball_alpha_3", true],
			["ball_alpha", "ball_3", false],
		]
	)
)

var base_key_cases: Array = (
	ParameterFactory
	. named_parameters(
		["key", "expected"],
		[
			["ball_1", "ball"],
			["ball_42", "ball"],
			["ball", "ball"],
			["ball_", "ball_"],
			["ball_x", "ball_x"],
			["ball_alpha_7", "ball_alpha"],
			["ball_1_2", "ball_1"],
			["", ""],
			["_5", ""],
		]
	)
)


func test_is_instance_matches_key_shape(row = use_parameters(is_instance_cases)) -> void:
	assert_eq(BallKey.is_instance(row.item_type, row.key), row.expected)


func test_base_key_strips_numeric_suffix(row = use_parameters(base_key_cases)) -> void:
	assert_eq(BallKey.base_key(row.key), row.expected)


func test_generate_skips_taken_numbers() -> void:
	var taken := {"ball_1": true, "ball_2": true, "ball_4": true}

	assert_eq(BallKey.generate("ball", taken), "ball_3")
	assert_eq(BallKey.generate("ball", {}), "ball_1")
