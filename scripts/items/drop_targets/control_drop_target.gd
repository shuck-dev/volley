@abstract class_name ControlDropTarget
extends Control

## DropTarget's contract for a Control, which cannot inherit it.

## Lower wins when several targets accept the same release, see ItemDragController.
@export var drop_priority: int = 0

## How the drag controller reaches this target through the shared contract.
var drop_site: DropSite = InterfaceSite.new(self)


class InterfaceSite:
	extends DropSite

	var _target: ControlDropTarget

	func _init(target: ControlDropTarget) -> void:
		_target = target

	func priority() -> int:
		return _target.drop_priority

	func can_accept(item: HeldBall, world_position: Vector2, screen_position: Vector2) -> bool:
		return _target.can_accept(item, world_position, screen_position)

	func accept(item: HeldBall, world_position: Vector2, gesture_velocity: Vector2) -> bool:
		return _target.accept(item, world_position, gesture_velocity)


func _ready() -> void:
	add_to_group(&"drop_targets")


@abstract
func can_accept(_item: HeldBall, _world_position: Vector2, _screen_position: Vector2) -> bool

## Returns true when the target actually took the item, so a refusal leaves it on the cursor.
@abstract func accept(_item: HeldBall, _world_position: Vector2, _gesture_velocity: Vector2) -> bool


func contains_screen_point(screen_position: Vector2) -> bool:
	return get_global_rect().has_point(screen_position)
