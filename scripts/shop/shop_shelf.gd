## The row of balls on the shop table, rolled fresh on each restock.

class_name ShopShelf
extends HBoxContainer

## Raised as each restocked item is laid out, so the shop can listen to it.
signal item_added(item: ShopItem)

const ShopItemScene: PackedScene = preload("res://scenes/shop/shop_item.tscn")

## How many balls the shelf offers and how restocks are priced.
@export var config: ShopConfig

## Set by the Shop before the first restock and handed to every item it lays out.
var drag_controller: ItemDragController

var _items: Array[ShopItem] = []


## Clears the shelf and rolls a fresh offering onto it.
func restock() -> void:
	clear()

	for definition: BallDefinition in _roll_offering():
		_add_item(definition)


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


## The balls the shop may offer, leaving out the starting balls every save is given.
static func sellable(definitions: Array[BallDefinition]) -> Array[BallDefinition]:
	var available: Array[BallDefinition] = []

	for definition: BallDefinition in definitions:
		if not definition.is_starting_ball:
			available.append(definition)

	return available


func _add_item(definition: BallDefinition) -> void:
	var item: ShopItem = ShopItemScene.instantiate()
	item.name = "ShopItem_%s" % definition.key

	add_child(item)

	_items.append(item)

	item.configure(definition)
	item.drag_controller = drag_controller

	item_added.emit(item)


func _roll_offering() -> Array[BallDefinition]:
	var available: Array[BallDefinition] = sellable(BallManager.items)
	available.shuffle()

	return available.slice(0, config.display_slots)
