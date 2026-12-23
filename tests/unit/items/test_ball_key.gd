extends GutTest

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


func test_key_with_item_type_and_two_digit_number_is_instance() -> void:
	var item_type := "ball"
	var key := "ball_42"

	var is_instance: bool = BallKey.is_instance(item_type, key)

	assert_true(is_instance)


func test_bare_item_type_without_suffix_is_not_instance() -> void:
	var item_type := "ball"
	var key := "ball"

	var is_instance: bool = BallKey.is_instance(item_type, key)

	assert_false(is_instance)


func test_key_with_empty_suffix_after_item_type_is_not_instance() -> void:
	var item_type := "ball"
	var key := "ball_"

	var is_instance: bool = BallKey.is_instance(item_type, key)

	assert_false(is_instance)


func test_key_with_underscore_inside_suffix_is_not_instance() -> void:
	var item_type := "ball"
	var key := "ball_1_2"

	var is_instance: bool = BallKey.is_instance(item_type, key)

	assert_false(is_instance)


func test_key_with_letter_after_digits_is_not_instance() -> void:
	var item_type := "ball"
	var key := "ball_1x"

	var is_instance: bool = BallKey.is_instance(item_type, key)

	assert_false(is_instance)


func test_key_not_starting_with_item_type_is_not_instance() -> void:
	var item_type := "ball"
	var key := "xball_1"

	var is_instance: bool = BallKey.is_instance(item_type, key)

	assert_false(is_instance)


func test_key_of_other_item_type_sharing_prefix_is_not_instance() -> void:
	var item_type := "ball"
	var key := "ball_alpha_1"

	var is_instance: bool = BallKey.is_instance(item_type, key)

	assert_false(is_instance)


func test_key_of_item_type_containing_underscore_is_instance() -> void:
	var item_type := "ball_alpha"
	var key := "ball_alpha_3"

	var is_instance: bool = BallKey.is_instance(item_type, key)

	assert_true(is_instance)


func test_key_of_shorter_item_type_is_not_instance_of_longer_item_type() -> void:
	var item_type := "ball_alpha"
	var key := "ball_3"

	var is_instance: bool = BallKey.is_instance(item_type, key)

	assert_false(is_instance)


func test_base_key_strips_numeric_suffix(row = use_parameters(base_key_cases)) -> void:
	assert_eq(BallKey.base_key(row.key), row.expected)


func test_generate_skips_taken_numbers() -> void:
	var taken := {"ball_1": true, "ball_2": true, "ball_4": true}

	assert_eq(BallKey.generate("ball", taken), "ball_3")
	assert_eq(BallKey.generate("ball", {}), "ball_1")
