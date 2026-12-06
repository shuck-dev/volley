class_name ShopShelf
extends Node2D

signal item_grabbed(item: ShopItem)
signal item_dropped(item: ShopItem)
signal item_refund_owed(item: ShopItem)

const ShopItemScene: PackedScene = preload("res://scenes/shop/shop_item.tscn")

@export var config: ShopConfig

## Set by the Shop before the first restock and handed to every item it lays out.
var drag_controller: ItemDragController

var _items: Array[ShopItem] = []


## Clears the table and rolls a fresh offering onto it.
func restock() -> void:
	clear()

	var offering: Array[BallDefinition] = _roll_offering()
	var count: int = offering.size()
	var spacing: float = config.item_spacing
	var start_x: float = -(count - 1) * spacing / 2.0

	for index in count:
		var definition: BallDefinition = offering[index]
		var slot := Vector2(start_x + index * spacing, config.item_row_height)

		_add_item(definition, slot)


func clear() -> void:
	for item: ShopItem in _items.duplicate():
		remove_item(item)


## Takes an item off the table.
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


func _add_item(definition: BallDefinition, slot: Vector2) -> void:
	var item: ShopItem = ShopItemScene.instantiate()
	item.name = "ShopItem_%s" % definition.key
	item.position = slot

	add_child(item)

	_items.append(item)

	item.configure(definition)
	item.drag_controller = drag_controller

	item.grabbed.connect(item_grabbed.emit)
	item.dropped.connect(item_dropped.emit)
	item.refund_owed.connect(item_refund_owed.emit)


func _roll_offering() -> Array[BallDefinition]:
	var available: Array[BallDefinition] = BallManager.items.duplicate()
	available.shuffle()

	return available.slice(0, config.display_slots)
