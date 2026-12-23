extends GutTest


func test_description_fills_percentages_from_levels() -> void:
	var definition := _definition(
		560.0, [80.0, 160.0, 240.0], "+{per_level}% per level, up to +{top}%."
	)

	assert_eq(definition.format_description(), "+14% per level, up to +43%.")


func test_description_reads_multiplier_levels_as_percentages() -> void:
	var definition := _definition(1.0, [0.25, 0.5, 0.75], "+{per_level}% dog speed")

	assert_eq(definition.format_description(), "+25% dog speed")


func test_description_rounds_half_percent_up() -> void:
	var definition := _definition(8.0, [1.0], "+{per_level}% speed")

	assert_eq(definition.format_description(), "+13% speed")


func test_description_uses_first_step_not_first_total() -> void:
	var definition := _definition(100.0, [50.0, 150.0], "+{per_level}% per level")

	assert_eq(definition.format_description(), "+100% per level")


func test_description_stays_as_written_when_it_has_no_placeholders() -> void:
	var definition := _definition(12.0, [4.0, 8.0, 12.0], "Makes shots straighter")

	assert_eq(definition.format_description(), "Makes shots straighter")


func test_description_stays_as_written_when_it_has_no_base() -> void:
	var definition := _definition(0.0, [80.0], "Reach balls that used to get past.")

	assert_eq(definition.format_description(), "Reach balls that used to get past.")


func test_description_leaves_no_token_when_it_has_only_per_level() -> void:
	var definition := _definition(560.0, [80.0, 160.0, 240.0], "+{per_level}% movement speed")

	assert_eq(definition.format_description(), "+14% movement speed")


func test_root_is_unlocked_when_nothing_is_owned() -> void:
	assert_true(_priced([20], &"").is_unlocked_by(0))


func test_upgrade_is_locked_until_requirement_is_owned() -> void:
	assert_false(_priced([20], &"movement_speed").is_unlocked_by(0))


func test_upgrade_unlocks_once_requirement_is_owned() -> void:
	assert_true(_priced([20], &"movement_speed").is_unlocked_by(1))


func test_next_cost_is_level_after_owned_one() -> void:
	assert_eq(_priced([20, 60, 150], &"").get_next_cost_at(1), 60)


func test_upgrade_is_maxed_only_at_last_level() -> void:
	var definition := _priced([20, 60], &"")

	assert_false(definition.is_maxed_at(1), "one short of the last level")
	assert_true(definition.is_maxed_at(2), "at the last level")


func test_owned_level_is_null_when_none_is_owned() -> void:
	assert_null(_priced([20, 60], &"").get_owned_level_at(0))


func test_owned_level_is_level_resource_owned() -> void:
	var definition := _priced([20, 60], &"")

	assert_eq(definition.get_owned_level_at(2), definition.levels[1])


func test_owned_level_is_last_level_when_owned_past_last() -> void:
	var definition := _priced([20, 60], &"")

	assert_eq(definition.get_owned_level_at(5), definition.levels[1])


func test_icon_is_card_icon_when_none_is_owned() -> void:
	assert_eq(_with_icons("card", ["first", "second"]).get_icon_uid_at(0), "card")


func test_icon_is_owned_level_icon() -> void:
	assert_eq(_with_icons("card", ["first", "second"]).get_icon_uid_at(2), "second")


func test_icon_is_card_icon_when_owned_level_has_none() -> void:
	assert_eq(_with_icons("card", ["first", ""]).get_icon_uid_at(2), "card")


func test_buying_needs_whole_next_cost() -> void:
	var definition := _priced([20, 60], &"")

	assert_true(definition.can_buy_at(1, 0, 60), "exactly the cost")
	assert_false(definition.can_buy_at(1, 0, 59), "one soul short")


func test_buying_is_refused_when_maxed_or_locked_however_rich() -> void:
	assert_false(_priced([20], &"").can_buy_at(1, 0, 1000), "maxed")
	assert_false(_priced([20], &"movement_speed").can_buy_at(0, 0, 1000), "locked")


func _priced(costs: Array[int], required: StringName) -> UpgradeDefinition:
	var definition := UpgradeDefinition.new()
	definition.required_upgrade = required

	for cost in costs:
		var level := UpgradeLevel.new()
		level.cost = cost
		definition.levels.append(level)

	return definition


func _with_icons(card_icon: String, level_icons: Array[String]) -> UpgradeDefinition:
	var definition := UpgradeDefinition.new()
	definition.icon_uid = card_icon

	for level_icon in level_icons:
		var level := UpgradeLevel.new()
		level.icon_uid = level_icon
		definition.levels.append(level)

	return definition


func _definition(base: float, values: Array[float], text: String) -> UpgradeDefinition:
	var definition := UpgradeDefinition.new()
	definition.description = text
	definition.stat_base_value = base

	for value in values:
		var level := UpgradeLevel.new()
		level.total_bonus = value
		definition.levels.append(level)

	return definition
