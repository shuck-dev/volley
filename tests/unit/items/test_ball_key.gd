extends GutTest

# Each row is what the original regex-per-call BallKey returned.
var is_instance_cases: Array = (
	ParameterFactory
	. named_parameters(
		["item_type", "key", "expected"],
		[
			["ball", "ball_1", true],  # normal instance key
			["ball", "ball_42", true],  # multi-digit suffix
			["ball", "ball", false],  # bare base key has no suffix
			["ball", "ball_", false],  # prefix only, empty suffix
			["ball", "ball_x", false],  # non-digit suffix
			["ball", "ball_1x", false],  # digits followed by a letter
			["ball", "ball_1_2", false],  # underscore inside the suffix
			["ball", "xball_1", false],  # prefix must start the key
			["ball", "ball_alpha_1", false],  # another item type sharing the prefix
			["ball", "", false],  # empty key
			["ball_alpha", "ball_alpha_3", true],  # item type containing an underscore
			["ball_alpha", "ball_3", false],  # shorter type is not the longer one
		]
	)
)

var base_key_cases: Array = (
	ParameterFactory
	. named_parameters(
		["key", "expected"],
		[
			["ball_1", "ball"],  # instance key drops its suffix
			["ball_42", "ball"],  # multi-digit suffix
			["ball", "ball"],  # bare base key is unchanged
			["ball_", "ball_"],  # empty suffix is not numeric
			["ball_x", "ball_x"],  # non-digit suffix is unchanged
			["ball_alpha_7", "ball_alpha"],  # only the final numeric suffix goes
			["ball_1_2", "ball_1"],  # only the last suffix goes
			["", ""],  # empty key
			["_5", ""],  # suffix-only key leaves an empty base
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
