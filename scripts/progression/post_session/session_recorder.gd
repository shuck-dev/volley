## Records what is in play at each save, so the time until the next launch can be paid for.

class_name SessionRecorder
extends Node

## The court whose play is recorded.
@export var court: Court


func _ready() -> void:
	SaveManager.saving.connect(_record_session)


func _record_session() -> void:
	var session: SessionState = SaveManager.session

	session.saved_at = Time.get_unix_time_from_system()
	session.autoplay_enabled = court.autoplay_controller.is_enabled()
	session.balls_in_play = BallTracker.count_owned_balls_in_play()
