## Predicts how long Sam keeps playing while the game is closed, and the loaded balls that takes.

class_name AbsencePrediction
extends RefCounted

## Seconds until the last ball is missed, or the whole absence when one is still up.
var seconds_played := 0.0

## Balls the feeder served, one for each miss it could replace.
var loaded_used := 0


## Plays [param seconds] out at the average rate in [param miss_record].
func _init(miss_record: MissRecord, seconds: float, balls_up: int, loaded_count: int) -> void:
	# With nothing in play, the feeder serves first.
	if balls_up == 0 and loaded_count > 0:
		balls_up = 1
		loaded_used = 1

	while balls_up > 0 and seconds_played < seconds:
		var misses_per_second: float = miss_record.misses_per_second(balls_up)
		var seconds_to_miss: float = 1.0 / misses_per_second if misses_per_second > 0.0 else INF

		if seconds_played + seconds_to_miss > seconds:
			seconds_played = seconds

			return

		seconds_played += seconds_to_miss

		if loaded_used < loaded_count:
			loaded_used += 1
		else:
			balls_up -= 1
