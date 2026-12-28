## A see-through copy of a character at a reference size, standing on the same floor line.

class_name SizeGhostOverlay
extends AnimatedSprite2D

## How far the drawn feet reach below the ground ray's tip, in pixels.
const FEET_BELOW_RAY := 19.0

## Sprite scale the ghost is drawn at, to compare the character's own against.
@export var reference_scale := 0.245

## The paddle whose character the ghost copies.
var paddle: Paddle


func _ready() -> void:
	visible = false


func _process(_delta: float) -> void:
	if not visible or paddle == null:
		return

	var character: AnimatedSprite2D = paddle.sprite

	sprite_frames = character.sprite_frames
	animation = character.animation
	frame = character.frame
	offset = character.offset
	scale = Vector2.ONE * reference_scale
	position = character.position + Vector2(0.0, _feet_alignment(character.scale.y))


# The sprite scales about its position, so a different scale moves the feet off the floor line.
func _feet_alignment(character_scale: float) -> float:
	var ray: RayCast2D = paddle.ground_ray
	var feet_y: float = ray.position.y + ray.target_position.y + FEET_BELOW_RAY

	return feet_y * (1.0 - reference_scale / character_scale)
