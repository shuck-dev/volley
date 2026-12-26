## How much soul the player has lately earned per second of live play, and when play last stopped.

class_name PlayRateState
extends SaveSlice

## Seconds of play after which older play counts half as much.
const HALF_LIFE_SECONDS := 600.0

## Soul earned, faded with age.
var soul := 0.0

## Time played, in seconds, faded with age.
var seconds := 0.0

## Unix time of the last save, in seconds, or zero before the first.
var saved_at := 0.0


## Counts [param elapsed] seconds of play.
func record_time(elapsed: float) -> void:
	var kept: float = pow(0.5, elapsed / HALF_LIFE_SECONDS)

	soul *= kept
	seconds = seconds * kept + elapsed


## Counts soul the player earned.
func record_soul(points: int) -> void:
	soul += points


## Soul earned per second of play, zero before any play is recorded.
func soul_per_second() -> float:
	if seconds <= 0.0:
		return 0.0

	return soul / seconds


## Forgets every measurement.
func clear() -> void:
	soul = 0.0
	seconds = 0.0
	saved_at = 0.0


## Writes the measurements as plain data.
func to_save_dict() -> Dictionary:
	return {
		"soul": soul,
		"seconds": seconds,
		"saved_at": saved_at,
	}


## Restores the measurements, reading an absent key as nothing recorded.
func apply_save_dict(data: Dictionary) -> void:
	soul = read_float(data, "soul")
	seconds = read_float(data, "seconds")
	saved_at = read_float(data, "saved_at")
