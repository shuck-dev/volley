class_name DevOverlay
extends Node2D

@export var racket_collider: RacketColliderOverlay
@export var ray_overlay: GroundRayOverlay
@export var state_label: AnimationStateLabel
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
