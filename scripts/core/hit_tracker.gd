## Refuses a repeat hit during a short cooldown.

class_name HitTracker
extends Node

const COOLDOWN := 0.2

var _cooldown := 0.0


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta


## Starts the cooldown and returns true, or returns false while the previous hit still cools down.
func try_hit() -> bool:
	if _cooldown > 0.0:
		return false

	_cooldown = COOLDOWN

	return true


## Ends any cooldown so the next hit may land at once.
func reset() -> void:
	_cooldown = 0.0
