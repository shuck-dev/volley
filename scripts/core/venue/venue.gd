class_name Venue
extends Node2D

@export var shop: Shop


func _ready() -> void:
	get_viewport().physics_object_picking = true
	_show_shop(ProgressionManager.is_shop_unlocked())
	ProgressionManager.shop_unlocked_changed.connect(_show_shop)


# The button lives on the interface bar, apart from the table, so it hides with the shop by hand.
func _show_shop(is_unlocked: bool) -> void:
	shop.visible = is_unlocked
	shop.shop_button.visible = is_unlocked
