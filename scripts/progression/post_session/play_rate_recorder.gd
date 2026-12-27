## Measures how much soul the player earns while the game is open.

class_name PlayRateRecorder
extends Node

## Seconds of play after which older play counts half as much.
@export var half_life_seconds := 600.0


func _ready() -> void:
	# A venue node starts after the managers pay for the absence, so that pay stays out of the rate.
	EconomyManager.soul_earned.connect(_on_soul_earned)
	SaveManager.saving.connect(_on_saving)


func _physics_process(delta: float) -> void:
	SaveManager.play_rate.record_time(delta, half_life_seconds)


func _on_soul_earned(points: int) -> void:
	SaveManager.play_rate.record_soul(points)


func _on_saving() -> void:
	SaveManager.play_rate.record_save(Time.get_unix_time_from_system())
