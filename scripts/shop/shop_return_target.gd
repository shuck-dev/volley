class_name ShopReturnTarget
extends DropTarget

## A ball being bought, released back over the shop, is handed back for a refund.

@export var shop: Shop


func can_accept(item: HeldBall, world_position: Vector2, _screen_position: Vector2) -> bool:
	return shop.is_carrying(item.key) and contains_point(world_position)


func accept(item: HeldBall, _world_position: Vector2, _gesture_velocity: Vector2) -> bool:
	item.discard()
	shop.take_back_purchase()

	return true
