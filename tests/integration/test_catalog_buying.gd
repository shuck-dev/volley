extends GutTest

const CourtScene: PackedScene = preload("res://scenes/court.tscn")
const ShopScene: PackedScene = preload("res://scenes/shop/shop.tscn")
const CatalogMenuScene: PackedScene = preload("res://scenes/shop/catalog_menu.tscn")
const STREAM_TIMEOUT_SECONDS: float = 10.0

var _court: Court
var _shop: Shop
var _catalog_menu: CatalogMenu
var _crate: CatalogItemDefinition


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	InputTestHelpers.use_real_input(self)

	_crate = CatalogManager.definitions[0]

	_court = CourtScene.instantiate()
	add_child_autofree(_court)

	await _open_shop()


func after_each() -> void:
	await get_tree().process_frame


func test_a_catalog_item_bought_is_paid_for_stands_in_the_court_and_shows_sold() -> void:
	var starting_balance: int = EconomyManager.get_soul_balance()

	await _open_catalog()

	assert_true(_catalog_menu.visible, "the book opens the catalog")
	assert_eq(_crate_entry().price_label.text, "%d Soul" % _crate.price)

	await InputTestHelpers.click_at(self, _crate_entry().soul_target())

	var bought: bool = await wait_until(
		func() -> bool: return CatalogManager.is_bought(_crate.key), STREAM_TIMEOUT_SECONDS
	)

	assert_true(bought, "pressing buy pays for the item")
	assert_eq(EconomyManager.get_soul_balance(), starting_balance - _crate.price)
	assert_eq(_crate_entry().buy_button.text, "Sold")
	assert_true(_crate_entry().buy_button.disabled, "a sold item cannot be bought again")
	assert_eq(_placed_crates().size(), 1, "the item stands in the court straight away")
	assert_eq(_placed_crates()[0].position, _court.catalog_item_spawn.position)
	assert_lt(
		_placed_crates()[0].z_index, _court.player_paddle.z_index, "the item stands behind Sam"
	)


func test_an_item_out_of_reach_cannot_be_bought() -> void:
	SaveManager.economy.soul_balance = _crate.price - 1

	await _open_catalog()

	assert_true(_crate_entry().buy_button.disabled, "buy is greyed out while soul is short")

	await InputTestHelpers.click_at(self, _crate_entry().soul_target())

	await wait_physics_frames(10)

	assert_false(CatalogManager.is_bought(_crate.key))
	assert_eq(EconomyManager.get_soul_balance(), _crate.price - 1)
	assert_true(_placed_crates().is_empty(), "nothing stands in the court")


func test_a_bought_item_stands_in_a_freshly_loaded_court() -> void:
	SaveManager.catalog.bought = [_crate.key]

	var reloaded_court: Court = CourtScene.instantiate()
	add_child_autofree(reloaded_court)

	await wait_physics_frames(2)

	assert_eq(_placed_crates_in(reloaded_court).size(), 1)


func test_pressing_the_backdrop_closes_the_catalog() -> void:
	await _open_catalog()

	await InputTestHelpers.click_at(self, Vector2(4, 4))

	assert_false(_catalog_menu.visible)


func _open_shop() -> void:
	var interface_layer := CanvasLayer.new()

	_catalog_menu = CatalogMenuScene.instantiate()

	_shop = ShopScene.instantiate()
	_shop.drag_controller = ItemDragController.new()
	_shop.catalog_menu = _catalog_menu
	_shop.slide_seconds = 0.0

	interface_layer.add_child(_shop.drag_controller)
	interface_layer.add_child(_shop)
	interface_layer.add_child(_catalog_menu)

	add_child_autofree(interface_layer)

	await wait_physics_frames(2)

	await InputTestHelpers.click_at(self, _shop.tab.get_global_rect().get_center())

	await wait_physics_frames(2)


func _open_catalog() -> void:
	await InputTestHelpers.click_at(self, _shop.shelf.catalog_button.get_global_rect().get_center())

	await wait_physics_frames(2)


func _crate_entry() -> CatalogEntry:
	for entry: Node in _catalog_menu.entry_list.get_children():
		if entry is CatalogEntry and (entry as CatalogEntry).definition == _crate:
			return entry

	return null


func _placed_crates() -> Array[Node2D]:
	return _placed_crates_in(_court)


func _placed_crates_in(court: Court) -> Array[Node2D]:
	var crates: Array[Node2D] = []

	for child: Node in court.get_children():
		if child.scene_file_path == _crate.scene.resource_path:
			crates.append(child)

	return crates
