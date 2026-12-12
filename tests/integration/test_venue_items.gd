extends GutTest

const CourtScene: PackedScene = preload("res://scenes/court.tscn")
const VenueItemPlacerScript: GDScript = preload("res://scripts/core/venue/venue_item_placer.gd")
const ITEM_SPAWN_POSITION: Vector2 = Vector2(300, 390)

var _court: Court


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	SaveManager.upgrades.levels[&"movement_speed"] = 1

	_court = CourtScene.instantiate()

	add_child_autofree(_court)


func test_buying_the_feeder_upgrade_stands_the_feeder_in_the_venue() -> void:
	var placer: VenueItemPlacer = _make_placer()

	assert_null(placer.find_placed(UpgradeManager.FEEDER_KEY), "nothing stands before the buy")

	assert_true(UpgradeManager.buy(UpgradeManager.FEEDER_KEY))

	assert_not_null(placer.find_placed(UpgradeManager.FEEDER_KEY))


func test_an_owned_feeder_stands_in_the_venue_when_it_loads() -> void:
	SaveManager.upgrades.levels[UpgradeManager.FEEDER_KEY] = 1

	var placer: VenueItemPlacer = _make_placer()

	assert_not_null(placer.find_placed(UpgradeManager.FEEDER_KEY))


func test_buying_a_stat_upgrade_stands_nothing_in_the_venue() -> void:
	var placer: VenueItemPlacer = _make_placer()

	assert_true(UpgradeManager.buy(&"return_angle"))

	assert_eq(placer.get_children().size(), 1, "only the spawn marker stands under the placer")


func _make_placer() -> VenueItemPlacer:
	var placer: VenueItemPlacer = VenueItemPlacerScript.new()
	placer.court = _court
	placer.drag_controller = autofree(ItemDragController.new())
	placer.item_spawn = Marker2D.new()
	placer.item_spawn.position = ITEM_SPAWN_POSITION

	placer.add_child(placer.item_spawn)

	add_child_autofree(placer)

	return placer
