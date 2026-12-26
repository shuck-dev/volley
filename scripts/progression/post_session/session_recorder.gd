## Records what is in play at each save, so the time until the next launch can be paid for.

class_name SessionRecorder
extends Node


func _ready() -> void:
	SaveManager.saving.connect(_record_session)


func _record_session() -> void:
	SaveManager.session.saved_at = Time.get_unix_time_from_system()
	SaveManager.session.balls_in_play = BallTracker.count_owned_balls_in_play()
