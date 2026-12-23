## The row of balls on the shop table, rolled fresh on each restock.

class_name ShopShelf
extends HBoxContainer

## Emitted when each restocked item is laid out.
signal item_added(item: ShopItem)

const ShopItemScene: PackedScene = preload("res://scenes/shop/shop_item.tscn")

## How many balls are laid out at once.
@export var display_slots: int = 4

var _copy_price_multiplier: float
var _drag_controller: ItemDragController
var _items: Array[ShopItem] = []


## Sets how prices rise per copy owned, and the controller that carries every bought ball.
func setup(copy_price_multiplier: float, drag_controller: ItemDragController) -> void:
	assert(drag_controller != null, "ShopShelf.setup needs a drag controller")

	_copy_price_multiplier = copy_price_multiplier
	_drag_controller = drag_controller


## Clears the shelf and rolls a fresh offering onto it.
func restock() -> void:
	clear()

	for definition: BallDefinition in _roll_offering():
		_add_item(definition)


## Removes and frees every item on the shelf.
func clear() -> void:
	for item: ShopItem in _items.duplicate():
		remove_item(item)


## Takes an item off the shelf.
func remove_item(item: ShopItem) -> void:
	_items.erase(item)
	remove_child(item)

	item.queue_free()


## What the balls currently laid out are worth at their base price.
func total_base_cost() -> int:
	var total: int = 0

	for item: ShopItem in _items:
		if item.ball_definition != null:
			total += item.ball_definition.base_cost

	return total


## Whether any ball is left for a restock to offer.
func has_stock() -> bool:
	return not _available().is_empty()


## Balls the shop offers, skipping starting ones and kinds owned past [param extra_owned_copies].
static func sellable(
	definitions: Array[BallDefinition],
	owned_counts: Dictionary[String, int],
	extra_owned_copies: int
) -> Array[BallDefinition]:
	var available: Array[BallDefinition] = []

	for definition: BallDefinition in definitions:
		if definition.is_starting_ball:
			continue

		var has_room_for_another: bool = owned_counts.get(definition.key, 0) <= extra_owned_copies

		if has_room_for_another:
			available.append(definition)

	return available


## Copies of each ball kind past its first that the shop may still offer.
static func extra_copies() -> int:
	return roundi(UpgradeManager.get_bonus(UpgradeManager.SHOP_COPIES_KEY))


func _add_item(definition: BallDefinition) -> void:
	var item: ShopItem = ShopItemScene.instantiate()
	item.name = "ShopItem_%s" % definition.key

	add_child(item)

	_items.append(item)

	item.configure(definition, _copy_price_multiplier)
	item.drag_controller = _drag_controller

	item_added.emit(item)


func _roll_offering() -> Array[BallDefinition]:
	var available: Array[BallDefinition] = _available()
	available.shuffle()

	return available.slice(0, display_slots)


func _available() -> Array[BallDefinition]:
	return sellable(BallManager.items, _owned_counts(), extra_copies())


func _owned_counts() -> Dictionary[String, int]:
	var owned_counts: Dictionary[String, int] = {}

	for definition: BallDefinition in BallManager.items:
		owned_counts[definition.key] = BallManager.get_owned_count(definition.key)

	return owned_counts
