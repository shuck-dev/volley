## A place to play with its own court, shop and camera.

class_name Venue
extends Node2D

## The venue's shop.
@export var shop: Shop


func _ready() -> void:
	get_viewport().physics_object_picking = true
	shop.set_available(ProgressionManager.is_shop_unlocked())
	ProgressionManager.shop_unlocked_changed.connect(shop.set_available)
