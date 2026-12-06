class_name DevOverlay
extends Node2D

@export var racket_collider: RacketColliderOverlay
@export var ray_overlay: GroundRayOverlay
@export var state_label: AnimationStateLabel


func set_racket_collider_visible(shown: bool) -> void:
	racket_collider.visible = shown


func set_ground_ray_visible(shown: bool) -> void:
	ray_overlay.visible = shown


func set_state_label_visible(shown: bool) -> void:
	state_label.visible = shown
