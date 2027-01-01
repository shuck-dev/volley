## Keeps a node on the head drawn in a sprite's current frame.

class_name HeadFollower
extends Node

## The sprite whose head is followed.
@export var sprite: AnimatedSprite2D

## The node kept on the head.
@export var follower: Node2D

## The head's place in each frame from the texture's centre, in texture pixels by animation.
@export var head_positions: Dictionary[StringName, PackedVector2Array]


func _ready() -> void:
	for animation: StringName in sprite.sprite_frames.get_animation_names():
		var frame_count := sprite.sprite_frames.get_frame_count(animation)
		var positions: PackedVector2Array = head_positions.get(animation, PackedVector2Array())

		assert(positions.size() == frame_count, "%s needs a head position a frame" % animation)


func _physics_process(_delta: float) -> void:
	var head_position: Vector2 = head_positions[sprite.animation][sprite.frame]

	follower.position = sprite.position + head_position * sprite.scale
