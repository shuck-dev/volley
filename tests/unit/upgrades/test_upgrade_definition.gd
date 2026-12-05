extends GutTest


func test_description_fills_percentages_from_the_levels() -> void:
	var definition := _definition(
		560.0, [80.0, 160.0, 240.0], "+{per_level}% per level, up to +{top}%."
	)

	assert_eq(definition.format_description(), "+14% per level, up to +43%.")


func test_description_rounds_to_the_nearest_percent() -> void:
	var definition := _definition(
		12.0, [4.0, 8.0, 12.0], "-{per_level}% per level, down to -{top}%."
	)

	assert_eq(definition.format_description(), "-33% per level, down to -100%.")


func test_description_without_a_base_stays_as_written() -> void:
	var definition := _definition(0.0, [80.0], "Reach balls that used to get past.")

	assert_eq(definition.format_description(), "Reach balls that used to get past.")


func test_empty_description_stays_empty() -> void:
	var definition := _definition(560.0, [80.0], "")

	assert_eq(definition.format_description(), "")


func _definition(base: float, values: Array, text: String) -> UpgradeDefinition:
	var definition := UpgradeDefinition.new()
	definition.description = text
	definition.stat_base_value = base

	for value in values:
		var level := UpgradeLevel.new()
		level.value = value
		definition.levels.append(level)

	return definition
