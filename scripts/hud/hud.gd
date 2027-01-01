## The kit, boards and buttons along the bottom of the screen.

class_name Hud
extends Control

@export_group("Venue")
## The volley the scoreboard counts.
@export var volley: Volley

## Switches who plays Sam.
@export var solo_controller: SoloController

## Carries a ball grabbed from the kit.
@export var drag_controller: ItemDragController

@export_group("Pieces")
## The kit's slots and the balls in them.
@export var ball_kit: BallKit

## The volley count on the scoreboard.
@export var volley_counter: VolleyCounter

## Turns Helping Hand on and off.
@export var helping_hand_button: HelpingHandButton


# A child is ready before its parent, so waiting for ready would be too late for the pieces.
func _enter_tree() -> void:
	volley_counter.setup(volley)
	helping_hand_button.setup(solo_controller)
	ball_kit.setup(drag_controller)
