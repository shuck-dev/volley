## Runs a looping recording while switched on, fading in as it starts and out as it stops.

class_name LoopingSound
extends AudioStreamPlayer

## Volume in decibels the loop fades from and back to, quiet enough to be silent.
const SILENT_DB := -60.0

## Seconds each start and stop fades over.
@export var fade_seconds := 0.15

var _full_volume_db := 0.0
var _fade: Tween


func _ready() -> void:
	_full_volume_db = volume_db
	volume_db = SILENT_DB


## Fades the loop in when [param is_running], and out to a stop when not.
func set_running(is_running: bool) -> void:
	if _fade != null:
		_fade.kill()

	if is_running and not playing:
		play()

	_fade = create_tween()

	_fade.tween_property(
		self, ^"volume_db", _full_volume_db if is_running else SILENT_DB, fade_seconds
	)

	if not is_running:
		_fade.tween_callback(stop)
