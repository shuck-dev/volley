@abstract class_name ControlDropTarget
extends Control

## DropTarget's contract for a Control, which extends Control instead of DropTarget.

## Lower wins when several targets accept the same release, see ItemDragController.
@export var drop_priority: int = 0

## This target's face in the typed drop contract.
var drop_site: DropSite = ControlSite.new(self)


## A [ControlDropTarget]'s face in the typed drop contract.
class ControlSite:
	extends DropSite

	var _target: ControlDropTarget

	func _init(target: ControlDropTarget) -> void:
		_target = target

	## Returns the priority that ranks this site against others accepting the same release.
	func priority() -> int:
		return _target.drop_priority

	## Asks the wrapped target whether it would take the item at these positions.
	func can_accept(item: HeldBall, world_position: Vector2, screen_position: Vector2) -> bool:
		return _target.can_accept(item, world_position, screen_position)

	## Hands the item to the wrapped target, returning whether it took it.
	func accept(item: HeldBall, world_position: Vector2, gesture_velocity: Vector2) -> bool:
		return _target.accept(item, world_position, gesture_velocity)


func _ready() -> void:
	add_to_group(&"drop_targets")


## Returns whether the target would take the item released here, without taking it.
@abstract
func can_accept(_item: HeldBall, _world_position: Vector2, _screen_position: Vector2) -> bool

## Returns true when the target actually took the item, so a refusal leaves it on the cursor.
@abstract func accept(_item: HeldBall, _world_position: Vector2, _gesture_velocity: Vector2) -> bool


## True when a screen position falls within the control's rectangle.
func contains_screen_point(screen_position: Vector2) -> bool:
	return get_global_rect().has_point(screen_position)
