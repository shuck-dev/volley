## Jitters a sprite for a moment.

class_name BallShake
extends Node

## The sprite that shakes.
@export var sprite: Sprite2D

## Pixels the sprite jitters each way at the shake's end.
@export var amplitude := 8.0

## Seconds a shake lasts.
@export var duration := 0.15

var _tween: Tween


## Jitters the sprite for a moment, restarting any shake already under way.
func shake() -> void:
	if sprite == null:
		return

	if _tween != null:
		_tween.kill()

	# Physics ticks keep the sprite in step with its interpolated body.
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_method(_jitter, 0.0, 1.0, duration)


func _on_ball_tier_advanced(_ball: Ball, _new_tier: int) -> void:
	shake()


func _jitter(progress: float) -> void:
	if progress >= 1.0:
		sprite.position = Vector2.ZERO

		return

	sprite.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amplitude * progress
