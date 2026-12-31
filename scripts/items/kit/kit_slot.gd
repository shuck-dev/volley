## A kit slot that shows its stored ball and takes a ball dropped on it.

class_name KitSlot
extends ControlDropTarget

signal pressed(ball_key: String)

## Wins over the world targets, so a release over the Kit lands here.
const KIT_DROP_PRIORITY: int = 10

## The ball slot inside this kit slot.
@export var ball_slot: BallSlot

## This slot's own independent destination index, set by BallKit when it instances the slot.
var slot_index: int = 0


func _ready() -> void:
	super._ready()

	drop_priority = KIT_DROP_PRIORITY

	ball_slot.pressed.connect(pressed.emit)


## True when the cursor is over this slot and it is empty, or already holds that exact ball.
func can_accept(item: HeldBall, _world_position: Vector2, screen_position: Vector2) -> bool:
	if item.is_temporary() or not contains_screen_point(screen_position):
		return false

	var occupant: String = BallManager.get_ball_in_kit_slot(slot_index)

	return occupant == "" or occupant == item.key


## Stores the ball and places it in this slot of the kit.
func accept(item: HeldBall, _world_position: Vector2, _gesture_velocity: Vector2) -> bool:
	item.store()
	BallManager.add_to_kit(item.key, slot_index)

	return true
