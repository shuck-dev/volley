## How much soul the player has lately earned per second of live play, and when play last stopped.

class_name PlayRateState
extends SaveSlice

## Soul earned, faded with age.
var soul_earned := 0.0

## Seconds of play, faded with age.
var seconds_played := 0.0

## Unix time of the last save, in seconds, or zero before the first.
var saved_at := 0.0


## Fades the earlier record by half per [param half_life] seconds, then counts [param elapsed] more.
func record_time(elapsed: float, half_life: float) -> void:
	var kept: float = pow(0.5, elapsed / half_life)

	soul_earned *= kept
	seconds_played = seconds_played * kept + elapsed


## Counts soul the player earned.
func record_soul(points: int) -> void:
	soul_earned += points


## Soul earned per second of play, zero before any play is recorded.
func soul_per_second() -> float:
	if seconds_played <= 0.0:
		return 0.0

	return soul_earned / seconds_played


## Forgets every measurement.
func clear() -> void:
	soul_earned = 0.0
	seconds_played = 0.0
	saved_at = 0.0


## Writes the measurements as plain data.
func to_save_dict() -> Dictionary:
	return {
		"soul_earned": soul_earned,
		"seconds_played": seconds_played,
		"saved_at": saved_at,
	}


## Restores the measurements, reading an absent key as nothing recorded.
func apply_save_dict(data: Dictionary) -> void:
	soul_earned = read_float(data, "soul_earned")
	seconds_played = read_float(data, "seconds_played")
	saved_at = read_float(data, "saved_at")
