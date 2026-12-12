extends GutTest

const CourtScene: PackedScene = preload("res://scenes/court.tscn")
const ShopScene: PackedScene = preload("res://scenes/shop/shop.tscn")
const ShopButtonScene: PackedScene = preload("res://scenes/shop/shop_button.tscn")
const CatalogueMenuScene: PackedScene = preload("res://scenes/shop/catalogue/catalogue_menu.tscn")

const CatalogueItemPlacerScript: GDScript = preload(
	"res://scripts/core/venue/catalogue_item_placer.gd"
)

const STREAM_TIMEOUT_SECONDS: float = 10.0
const ITEM_SPAWN_POSITION: Vector2 = Vector2(300, 390)

var _court: Court
var _placer: CatalogueItemPlacer
var _shop: Shop
var _catalogue_menu: CatalogueMenu
var _crate: CatalogueItemDefinition


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	InputTestHelpers.use_real_input(self)

	_crate = CatalogueManager.definitions[0]

	_court = CourtScene.instantiate()
	add_child_autofree(_court)

	_placer = _make_placer()

	await _open_shop()


func after_each() -> void:
	await get_tree().process_frame


func test_a_catalogue_item_bought_is_paid_for_stands_in_the_court_and_shows_sold() -> void:
	var starting_balance: int = EconomyManager.get_soul_balance()

	await _open_catalogue()

	assert_true(_catalogue_menu.visible, "the book opens the catalogue")
	assert_eq(_crate_entry().price_label.text, "%d Soul" % _crate.price)

	await InputTestHelpers.click_at(self, _crate_entry().soul_target())

	var bought: bool = await wait_until(
		func() -> bool: return CatalogueManager.is_bought(_crate.key), STREAM_TIMEOUT_SECONDS
	)

	assert_true(bought, "pressing buy pays for the item")
	assert_eq(EconomyManager.get_soul_balance(), starting_balance - _crate.price)
	assert_eq(_crate_entry().buy_button.text, "Sold")
	assert_true(_crate_entry().buy_button.disabled, "a sold item cannot be bought again")
	assert_eq(_placed_crates().size(), 1, "the item stands in the court straight away")
	assert_eq(_placed_crates()[0].position, ITEM_SPAWN_POSITION)
	assert_lt(
		_placed_crates()[0].z_index, _court.player_paddle.z_index, "the item stands behind Sam"
	)


func test_too_little_soul_cannot_buy_an_item() -> void:
	SaveManager.economy.soul_balance = _crate.price - 1

	await _open_catalogue()

	assert_true(_crate_entry().buy_button.disabled, "buy is greyed out while soul is short")

	await InputTestHelpers.click_at(self, _crate_entry().soul_target())

	await wait_physics_frames(10)

	assert_false(CatalogueManager.is_bought(_crate.key))
	assert_eq(EconomyManager.get_soul_balance(), _crate.price - 1)
	assert_true(_placed_crates().is_empty(), "nothing stands in the court")


func test_a_bought_item_is_in_the_court_when_it_loads() -> void:
	SaveManager.catalogue.bought = [_crate.key]

	var reloaded_placer: CatalogueItemPlacer = _make_placer()

	await wait_physics_frames(2)

	assert_eq(_placed_crates_in(reloaded_placer).size(), 1)


func test_pressing_the_backdrop_closes_the_catalogue() -> void:
	await _open_catalogue()

	await InputTestHelpers.click_at(self, Vector2(4, 4))

	assert_false(_catalogue_menu.visible)


func _make_placer() -> CatalogueItemPlacer:
	var placer: CatalogueItemPlacer = CatalogueItemPlacerScript.new()
	placer.court = _court
	placer.drag_controller = autofree(ItemDragController.new())
	placer.item_spawn = Marker2D.new()
	placer.item_spawn.position = ITEM_SPAWN_POSITION

	placer.add_child(placer.item_spawn)

	add_child_autofree(placer)

	return placer


func _open_shop() -> void:
	var interface_layer := CanvasLayer.new()

	_catalogue_menu = CatalogueMenuScene.instantiate()

	var beside := Control.new()
	beside.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)

	var shop_button: ShopButton = ShopButtonScene.instantiate()

	_shop = ShopScene.instantiate()
	_shop.shop_button = shop_button
	_shop.beside = beside
	_shop.drag_controller = ItemDragController.new()
	_shop.catalogue_menu = _catalogue_menu
	_shop.slide_seconds = 0.0

	interface_layer.add_child(_shop.drag_controller)
	interface_layer.add_child(beside)
	interface_layer.add_child(shop_button)
	interface_layer.add_child(_shop)
	interface_layer.add_child(_catalogue_menu)

	add_child_autofree(interface_layer)

	await wait_physics_frames(2)

	await InputTestHelpers.click_at(self, _shop.shop_button.get_global_rect().get_center())

	await wait_physics_frames(2)


func _open_catalogue() -> void:
	await InputTestHelpers.click_at(
		self, _shop.shelf.catalogue_button.get_global_rect().get_center()
	)

	await wait_physics_frames(2)


func _crate_entry() -> CatalogueEntry:
	for entry: Node in _catalogue_menu.entry_list.get_children():
		if entry is CatalogueEntry and (entry as CatalogueEntry).definition == _crate:
			return entry

	return null


func _placed_crates() -> Array[Node2D]:
	return _placed_crates_in(_placer)


func _placed_crates_in(placer: CatalogueItemPlacer) -> Array[Node2D]:
	var crates: Array[Node2D] = []

	for child: Node in placer.get_children():
		if child.scene_file_path == _crate.scene.resource_path:
			crates.append(child)

	return crates
