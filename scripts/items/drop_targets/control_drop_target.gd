@abstract class_name ControlDropTarget
extends Control

## Does what [DropTarget] does, for a node that has to extend Control.

## Lower wins when several targets accept the same release.
@export var drop_priority: int = 0

## This target's face in the typed drop contract.
var drop_site: DropSite = ControlSite.new(self)


## The [DropSite] for a [ControlDropTarget].
class ControlSite:
	extends DropSite

	var _target: ControlDropTarget

	func _init(target: ControlDropTarget) -> void:
		_target = target

	## Returns the priority that ranks this site against others accepting the same release.
	func priority() -> int:
		return _target.drop_priority

	## Takes every ball at the cursor, since a control places the ball itself.
	func landing_point(cursor_position: Vector2, _hand_offset: Vector2) -> Vector2:
		return cursor_position

	## Asks the wrapped target whether it would take the item at these positions.
	func can_accept(item: HeldBall, world_position: Vector2, screen_position: Vector2) -> bool:
		return _target.can_accept(item, world_position, screen_position)

	## Hands the item to the wrapped target, returning whether it took it.
	func accept(item: HeldBall, world_position: Vector2, gesture_velocity: Vector2) -> bool:
		return _target.accept(item, world_position, gesture_velocity)


func _ready() -> void:
	add_to_group(&"drop_targets")


## Whether the target would take the item released here.
@abstract
func can_accept(_item: HeldBall, _world_position: Vector2, _screen_position: Vector2) -> bool

## Returns true if it takes the item, or false to leave it on the cursor.
@abstract func accept(_item: HeldBall, _world_position: Vector2, _gesture_velocity: Vector2) -> bool


## True when a screen position falls within the control's rectangle.
func contains_screen_point(screen_position: Vector2) -> bool:
	return get_global_rect().has_point(screen_position)
