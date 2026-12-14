extends GutTest

var continuation_lock_cases: Array = (
	ParameterFactory
	. named_parameters(
		["first_card_level", "expected_unlocked"],
		[
			[1, false],  # owned but below max
			[3, true],  # maxed
		]
	)
)


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [])


func test_continuation_card_opens_only_when_continued_card_is_maxed(
	row = use_parameters(continuation_lock_cases)
) -> void:
	SaveManager.upgrades.levels[&"multiplier_cap"] = row.first_card_level

	assert_eq(UpgradeManager.is_unlocked(&"multiplier_cap_2"), row.expected_unlocked)


func test_bonus_sums_owned_levels_of_line_and_its_continuation_cards() -> void:
	SaveManager.upgrades.levels[&"multiplier_cap"] = 2
	SaveManager.upgrades.levels[&"multiplier_cap_2"] = 1

	var expected_bonus := (
		UpgradeManager.definitions[&"multiplier_cap"].levels[1].value
		+ UpgradeManager.definitions[&"multiplier_cap_2"].levels[0].value
	)

	assert_eq(UpgradeManager.get_bonus(UpgradeManager.MULTIPLIER_CAP_KEY), expected_bonus)
