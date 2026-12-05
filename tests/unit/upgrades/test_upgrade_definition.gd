extends GutTest


func test_description_fills_percentages_from_the_levels() -> void:
	var definition := _definition(
		560.0, [80.0, 160.0, 240.0], "+{per_level}% per level, up to +{top}%."
	)

	assert_eq(definition.format_description(), "+14% per level, up to +43%.")


func test_description_rounds_a_half_percent_up() -> void:
	var definition := _definition(8.0, [1.0], "+{per_level}% speed")

	assert_eq(definition.format_description(), "+13% speed")


func test_description_uses_the_first_step_not_the_first_total() -> void:
	var definition := _definition(100.0, [50.0, 150.0], "+{per_level}% per level")

	assert_eq(definition.format_description(), "+100% per level")


func test_description_without_placeholders_stays_as_written() -> void:
	var definition := _definition(12.0, [4.0, 8.0, 12.0], "Makes shots straighter")

	assert_eq(definition.format_description(), "Makes shots straighter")


func test_description_without_a_base_stays_as_written() -> void:
	var definition := _definition(0.0, [80.0], "Reach balls that used to get past.")

	assert_eq(definition.format_description(), "Reach balls that used to get past.")


func test_description_with_only_per_level_leaves_no_token() -> void:
	var definition := _definition(560.0, [80.0, 160.0, 240.0], "+{per_level}% movement speed")

	assert_eq(definition.format_description(), "+14% movement speed")


func _definition(base: float, values: Array[float], text: String) -> UpgradeDefinition:
	var definition := UpgradeDefinition.new()
	definition.description = text
	definition.stat_base_value = base

	for value in values:
		var level := UpgradeLevel.new()
		level.value = value
		definition.levels.append(level)

	return definition
