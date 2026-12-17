class_name HoverBob
extends Node

@export var sprite: AnimatedSprite2D
@export var amplitude: float = 10.0
@export var frequency: float = 3.0

var _tween: Tween


func _ready() -> void:
	if sprite == null:
		return

	sprite.animation_changed.connect(_on_animation_changed)

	# A sprite loaded already on ready_flying starts its bob here, as the signal fires on a change.
	_on_animation_changed()


func _on_animation_changed() -> void:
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
