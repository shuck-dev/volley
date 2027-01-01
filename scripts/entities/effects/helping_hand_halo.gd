## A ring of light worn while Helping Hand is on.

class_name HelpingHandHalo
extends Sprite2D

@export_group("Switching")
## Seconds the flicker takes as the light comes on.
@export var flicker_seconds := 0.3

## The brightness the flicker passes through, ending fully lit at 1.
@export var flicker_levels: Array[float] = [0.8, 0.25, 1.0]

## Seconds the light takes to fade out.
@export var fade_seconds := 0.4

var _switch_tween: Tween


## Lights the halo while the player controls Sam.
func setup(solo_controller: SoloController) -> void:
	assert(solo_controller != null)

	modulate.a = 0.0 if solo_controller.is_enabled() else 1.0

	solo_controller.solo_toggled.connect(_on_solo_toggled)


func _on_solo_toggled(is_alone: bool) -> void:
	if _switch_tween != null:
		_switch_tween.kill()

	_switch_tween = create_tween()

	if is_alone:
		_switch_tween.tween_property(self, "modulate:a", 0.0, fade_seconds)

		return

	for brightness: float in flicker_levels:
		_switch_tween.tween_property(
			self, "modulate:a", brightness, flicker_seconds / flicker_levels.size()
		)
