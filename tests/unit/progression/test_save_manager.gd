extends GutTest

const SaveManagerScript: GDScript = preload("res://scripts/progression/save/save_manager.gd")

var first_readable_save_cases: Array = (
	ParameterFactory
	. named_parameters(
		["primary", "fallbacks", "expected"],
		[
			["{garbage", ['{"soul": 1}'], {"soul": 1.0}],  # garbage primary falls back
			["[1]", ['{"soul": 1}'], {"soul": 1.0}],  # valid JSON that is no Dictionary falls back
			['{"soul": 2}', ['{"soul": 1}'], {"soul": 2.0}],  # a readable primary wins
			["{}", ['{"soul": 1}'], {}],  # an empty save still counts as found
			["", ["{garbage"], null],  # nothing readable
		]
	)
)


func test_first_readable_save_picks_the_first_dictionary(
	row = use_parameters(first_readable_save_cases)
) -> void:
	var fallbacks: Array[String] = []
	fallbacks.assign(row.fallbacks)

	assert_eq(SaveManagerScript.first_readable_save(row.primary, fallbacks), row.expected)
