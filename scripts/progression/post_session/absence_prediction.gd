## Predicts how long Sam keeps playing while the game is closed, and the loaded balls that takes.

class_name AbsencePrediction
extends RefCounted

## Seconds until the last ball is missed, or the whole absence when one is still in play.
var seconds_played := 0.0

## Loaded balls the feeder serves while the game is closed.
var loaded_used := 0

## Balls Sam misses while the game is closed.
var misses := 0


## Plays [param seconds] out at the average rate in [param miss_record].
func _init(miss_record: MissRecord, seconds: float, balls_in_play: int, loaded_count: int) -> void:
	# With nothing in play, the feeder serves first.
	if balls_in_play == 0 and loaded_count > 0:
		balls_in_play = 1
		loaded_used = 1

	while balls_in_play > 0 and seconds_played < seconds:
		var misses_per_second: float = miss_record.misses_per_second(balls_in_play)
		var seconds_to_miss: float = 1.0 / misses_per_second if misses_per_second > 0.0 else INF

		if seconds_played + seconds_to_miss > seconds:
			seconds_played = seconds

			return

		seconds_played += seconds_to_miss
		misses += 1

		if loaded_used < loaded_count:
			loaded_used += 1
		else:
			balls_in_play -= 1
