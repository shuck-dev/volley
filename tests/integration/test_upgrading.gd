extends GutTest

const BOARD_TIMEOUT_SECONDS: float = 2.0


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])


func after_each() -> void:
	await get_tree().process_frame


func test_open_upgrade_board_and_buy_feeder() -> void:
	_own_path_to(UpgradeManager.FEEDER_KEY)

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var menu: UpgradeMenu = VenueTestHelpers.find_in_venue(venue, "UpgradeMenu")
	var placer: VenueItemPlacer = VenueTestHelpers.find_in_venue(venue, "VenueItems")

	var opened: bool = await VenueTestHelpers.click_until(
		self,
		VenueTestHelpers.find_in_venue(venue, "UpgradesButton"),
		func() -> bool: return menu.screen.visible,
		BOARD_TIMEOUT_SECONDS
	)

	assert_true(opened, "the Upgrades button opens the board")

	var feeder_node: UpgradeNode = VenueTestHelpers.find_in_venue(venue, "FeederNode")
	var balance_before_feeder: int = EconomyManager.get_soul_balance()
	var feeder_price: int = feeder_node.upgrade.get_next_cost_at(0)

	await InputTestHelpers.click_at(self, feeder_node.face.get_global_rect().get_center())

	var feeder: Node2D = placer.find_placed(UpgradeManager.FEEDER_KEY)

	assert_eq(EconomyManager.get_soul_balance(), balance_before_feeder - feeder_price)
	assert_not_null(feeder, "the feeder stands in the venue")
	assert_true(feeder.is_visible_in_tree())


# Owning the whole path at top level keeps the test true whatever order the board takes.
func _own_path_to(upgrade_key: StringName) -> void:
	var required_key := UpgradeManager.definitions[upgrade_key].required_upgrade

	while required_key != &"":
		var definition: UpgradeDefinition = UpgradeManager.definitions[required_key]
		SaveManager.upgrades.levels[required_key] = definition.levels.size()

		required_key = definition.required_upgrade
