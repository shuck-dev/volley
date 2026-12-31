## Bobs a sprite up and down while its flying ready animation plays.

class_name HoverBob
extends Node

## The sprite that bobs.
@export var sprite: AnimatedSprite2D

## Pixels the sprite bobs each way.
@export var amplitude: float = 10.0

## Bobs per second, where 0 or less holds the sprite still.
@export var frequency: float = 3.0

var _tween: Tween


func _ready() -> void:
	if sprite == null:
		return

	sprite.animation_changed.connect(_match_animation)

	_match_animation()


func _match_animation() -> void:
	if _tween != null:
		_tween.kill()

	if sprite.animation != &"ready_flying" or frequency <= 0.0:
		sprite.position.y = 0.0

		return

	# Physics ticks keep the sprite in step with its interpolated body.
	_tween = create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_method(_bob, 0.0, TAU, TAU / frequency)


func _bob(phase: float) -> void:
	sprite.position.y = sin(phase) * amplitude
