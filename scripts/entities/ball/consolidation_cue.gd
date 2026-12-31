## The star burst a ball shows on a tier advance.

class_name ConsolidationCue
extends CPUParticles2D


## Replays the one-shot star burst from this single reused instance.
func fire() -> void:
	restart()
	emitting = true


func _on_ball_tier_advanced(_ball: Ball, _new_tier: int) -> void:
	fire()
