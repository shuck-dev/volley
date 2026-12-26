## Records what is in play at each save, so play between sessions can carry on from there.

class_name SessionRecorder
extends Node

## The court whose play is recorded.
@export var court: Court

## Stands the items the player owns in the venue.
@export var item_placer: VenueItemPlacer


func _ready() -> void:
	SaveManager.saving.connect(_record_session)


func _record_session() -> void:
	var session: SessionState = SaveManager.session

	session.saved_at = Time.get_unix_time_from_system()
	session.autoplay_enabled = court.autoplay_controller.is_enabled()
	session.volley_count = court.volley_count()
	session.rallies = BallTracker.rallies_in_play()
	session.has_partner = court.partner_paddle != null
	session.flight_distance = court.flight_distance()

	var feeder := item_placer.find_placed(UpgradeManager.FEEDER_KEY) as Feeder

	session.serve_interval = 0.0 if feeder == null else feeder.serve_interval()
	session.seconds_to_serve = 0.0 if feeder == null else feeder.serve_timer.time_left
