## Measures how much soul the player earns while the game is open.

class_name PlayRateRecorder
extends Node


func _ready() -> void:
	EconomyManager.soul_earned.connect(_on_soul_earned)
	SaveManager.saving.connect(_on_saving)


func _physics_process(delta: float) -> void:
	SaveManager.play_rate.record_time(delta)


func _on_soul_earned(points: int) -> void:
	SaveManager.play_rate.record_soul(points)


func _on_saving() -> void:
	SaveManager.play_rate.saved_at = Time.get_unix_time_from_system()
