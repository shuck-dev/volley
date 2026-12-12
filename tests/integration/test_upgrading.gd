extends GutTest

const BOARD_TIMEOUT_SECONDS: float = 2.0

var _venue: Venue


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	_venue = await VenueTestHelpers.open_venue(self)


func after_each() -> void:
	await get_tree().process_frame


func test_open_upgrade_board_and_buy_movement_speed_then_feeder() -> void:
	var menu: UpgradeMenu = VenueTestHelpers.find_in_venue(_venue, "UpgradeMenu")
	var placer: VenueItemPlacer = VenueTestHelpers.find_in_venue(_venue, "VenueItems")

	var opened: bool = await VenueTestHelpers.click_until(
		self,
		VenueTestHelpers.find_in_venue(_venue, "UpgradesButton"),
		func() -> bool: return menu.screen.visible,
		BOARD_TIMEOUT_SECONDS
	)

	assert_true(opened, "the Upgrades button opens the board")

	var movement_node: UpgradeNode = VenueTestHelpers.find_in_venue(_venue, "MovementSpeedNode")
	var feeder_node: UpgradeNode = VenueTestHelpers.find_in_venue(_venue, "FeederNode")
	var balance_before_movement: int = EconomyManager.get_soul_balance()
	var movement_price: int = movement_node.upgrade.get_next_cost_at(0)

	await InputTestHelpers.click_at(self, movement_node.face.get_global_rect().get_center())

	assert_eq(
		EconomyManager.get_soul_balance(),
		balance_before_movement - movement_price,
		"buying the node it hangs from costs its price"
	)

	var balance_before_feeder: int = EconomyManager.get_soul_balance()
	var feeder_price: int = feeder_node.upgrade.get_next_cost_at(0)

	await InputTestHelpers.click_at(self, feeder_node.face.get_global_rect().get_center())

	var feeder: Node2D = placer.find_placed(UpgradeManager.FEEDER_KEY)

	assert_eq(EconomyManager.get_soul_balance(), balance_before_feeder - feeder_price)
	assert_not_null(feeder, "the feeder stands in the venue")
	assert_true(feeder.is_visible_in_tree())
