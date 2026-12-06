class_name HitTracker
extends Node

const COOLDOWN := 0.2

var _timer: Timer


func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true

	add_child(_timer)


func try_hit() -> bool:
	if not _timer.is_stopped():
		return false

	_timer.start(COOLDOWN)

	return true


func reset() -> void:
	_timer.stop()
