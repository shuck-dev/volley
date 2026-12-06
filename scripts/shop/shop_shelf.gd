## The row of balls on the shop table, rolled fresh on each restock.

class_name ShopShelf
extends HBoxContainer

## Raised when an item on the shelf starts being bought.
signal item_grabbed(item: ShopItem)

## Raised when an item is let go before its price streamed in.
signal item_dropped(item: ShopItem)

## Raised when an item's soul is owed back.
signal item_refund_owed(item: ShopItem)

## Raised when the cursor comes to rest on an item.
signal item_hovered(item: ShopItem)

## Raised when the cursor leaves an item.
signal item_unhovered(item: ShopItem)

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


## Takes every item off the shelf.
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


func _add_item(definition: BallDefinition) -> void:
	var item: ShopItem = ShopItemScene.instantiate()
	item.name = "ShopItem_%s" % definition.key

	add_child(item)

	_items.append(item)

	item.configure(definition)
	item.drag_controller = drag_controller

	item.grabbed.connect(item_grabbed.emit)
	item.dropped.connect(item_dropped.emit)
	item.refund_owed.connect(item_refund_owed.emit)
	item.hovered.connect(item_hovered.emit)
	item.unhovered.connect(item_unhovered.emit)


func _roll_offering() -> Array[BallDefinition]:
	var available: Array[BallDefinition] = BallManager.items.duplicate()
	available.shuffle()

	return available.slice(0, config.display_slots)
