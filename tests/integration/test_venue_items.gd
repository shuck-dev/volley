extends GutTest

const CourtScene: PackedScene = preload("res://scenes/court.tscn")
const UpgradeMenuScene: PackedScene = preload("res://scenes/hud/upgrade_menu.tscn")
const VenueItemPlacerScript: GDScript = preload("res://scripts/core/venue/venue_item_placer.gd")
const ITEM_SPAWN_POSITION: Vector2 = Vector2(300, 390)

var _court: Court


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	InputTestHelpers.use_real_input(self)
	SaveManager.upgrades.levels[&"movement_speed"] = 1

	_court = CourtScene.instantiate()

	add_child_autofree(_court)


func test_clicking_the_feeder_on_the_board_places_the_feeder_in_the_venue() -> void:
	var placer: VenueItemPlacer = _make_placer()
	var menu: UpgradeMenu = await _open_board()
	var feeder_node: UpgradeNode = menu.find_child("FeederNode", true, false)

	assert_null(placer.find_placed(UpgradeManager.FEEDER_KEY), "no feeder is placed before the buy")

	await InputTestHelpers.click_at(self, feeder_node.face.get_global_rect().get_center())

	assert_not_null(placer.find_placed(UpgradeManager.FEEDER_KEY))


func test_an_owned_feeder_is_placed_in_the_venue_on_load() -> void:
	SaveManager.upgrades.levels[UpgradeManager.FEEDER_KEY] = 1

	var placer: VenueItemPlacer = _make_placer()

	assert_not_null(placer.find_placed(UpgradeManager.FEEDER_KEY))


func _make_placer() -> VenueItemPlacer:
	var placer: VenueItemPlacer = VenueItemPlacerScript.new()
	placer.court = _court
	placer.drag_controller = autofree(ItemDragController.new())
	placer.item_spawn = Marker2D.new()
	placer.item_spawn.position = ITEM_SPAWN_POSITION

	placer.add_child(placer.item_spawn)

	add_child_autofree(placer)

	return placer


func _open_board() -> UpgradeMenu:
	var interface_layer := CanvasLayer.new()
	var menu: UpgradeMenu = UpgradeMenuScene.instantiate()
	menu.open_button = Button.new()
	menu.open_button.size = Vector2(40, 40)

	interface_layer.add_child(menu.open_button)
	interface_layer.add_child(menu)

	add_child_autofree(interface_layer)

	await wait_physics_frames(2)

	await InputTestHelpers.click_at(self, menu.open_button.get_global_rect().get_center())

	await wait_physics_frames(2)

	return menu
