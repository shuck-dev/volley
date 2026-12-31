## Counts the volleys of the rally being played.

class_name Volley
extends Node

## Emitted on each hit, and with zero once the rally is over.
signal count_changed(count: int)

var _streak: VolleyStreakTracker


func _ready() -> void:
	_streak = VolleyStreakTracker.new(SaveManager.records.personal_volley_best)

	BallTracker.last_ball_left_play.connect(_on_last_ball_left_play)


## Counts a hit and offers the new count as a personal best.
func record_hit() -> void:
	_streak.record_hit()

	count_changed.emit(_streak.count)

	SaveManager.records.record_volley(_streak.count)


## True once the rally is longer than the personal best it started with.
func has_beaten_personal_best() -> bool:
	return _streak.has_beaten_best()


func _on_last_ball_left_play() -> void:
	_streak.end_rally()

	count_changed.emit(_streak.count)
