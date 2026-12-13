extends GutTest

const SaveManagerScript: GDScript = preload("res://scripts/progression/save/save_manager.gd")

var first_readable_save_cases: Array = (
	ParameterFactory
	. named_parameters(
		["primary", "fallbacks", "expected"],
		[
			["{garbage", ['{"soul": 1}'], {"soul": 1.0}],
			["[1]", ['{"soul": 1}'], {"soul": 1.0}],
			['{"soul": 2}', ['{"soul": 1}'], {"soul": 2.0}],
			["{}", ['{"soul": 1}'], {}],
			["", ["{garbage"], null],
		]
	)
)


func test_first_readable_save_picks_first_dictionary(
	row = use_parameters(first_readable_save_cases)
) -> void:
	var fallbacks: Array[String] = []
	fallbacks.assign(row.fallbacks)

	assert_eq(SaveManagerScript.first_readable_save(row.primary, fallbacks), row.expected)
