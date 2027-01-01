## Keeps a node on the head drawn in a sprite's current frame.

class_name HeadFollower
extends Node

## The sprite whose head is followed.
@export var sprite: AnimatedSprite2D

## The node kept on the head.
@export var follower: Node2D

## The head's place in each frame from the texture's centre, in texture pixels by animation.
@export var head_positions: Dictionary[StringName, PackedVector2Array]


func _physics_process(_delta: float) -> void:
	if not head_positions.has(sprite.animation):
		return

	var frames: PackedVector2Array = head_positions[sprite.animation]
	var frame_index := mini(sprite.frame, frames.size() - 1)

	follower.position = sprite.position + frames[frame_index] * sprite.scale
