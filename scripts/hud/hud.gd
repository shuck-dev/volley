## The kit, boards and buttons along the bottom of the screen.

class_name Hud
extends Control

@export_group("Venue")
## The volley the scoreboard counts.
@export var volley: Volley

## The autoplay the button switches and the tag announces.
@export var autoplay_controller: AutoplayController

## Carries a ball grabbed from the kit.
@export var drag_controller: ItemDragController

@export_group("Pieces")
## The kit's slots and the balls in them.
@export var ball_kit: BallKit

## The volley count on the scoreboard.
@export var volley_counter: VolleyCounter

## Turns autoplay on and off.
@export var autoplay_button: AutoplayButton

## Pops a tag when autoplay switches.
@export var autoplay_indicator: AutoplayIndicator


# A child is ready before its parent, so waiting for ready would be too late for the pieces.
func _enter_tree() -> void:
	volley_counter.setup(volley)
	autoplay_button.setup(autoplay_controller)
	autoplay_indicator.setup(autoplay_controller)
	ball_kit.setup(drag_controller)
