## The dev drawings attached to one paddle.

class_name DevOverlay
extends Node2D

## Outlines the paddle's racket hitbox.
@export var racket_collider: RacketColliderOverlay

## Draws the paddle's ground ray.
@export var ray_overlay: GroundRayOverlay

## Shows the paddle's animation name.
@export var state_label: AnimationStateLabel

## A see-through copy of the paddle's character at the reference size.
@export var size_ghost: SizeGhostOverlay


## Shows or hides the racket collider drawing.
func set_racket_collider_visible(shown: bool) -> void:
	racket_collider.visible = shown


## Shows or hides the ground ray drawing.
func set_ground_ray_visible(shown: bool) -> void:
	ray_overlay.visible = shown


## Shows or hides the animation state label.
func set_state_label_visible(shown: bool) -> void:
	state_label.visible = shown


## Shows or hides the character's reference size ghost.
func set_size_ghost_visible(shown: bool) -> void:
	size_ghost.visible = shown
