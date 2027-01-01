## What the player's recent play earned and missed, and the latest time of any save.

class_name PlayRateState
extends SaveSlice

## Soul earned, counting recent play more.
var soul_earned := 0.0

## Seconds played with a ball in play, counting recent play more.
var seconds_played := 0.0

## Latest Unix time any save has read, in seconds, or zero before the first.
var saved_at := 0.0

## How often Sam has lately missed.
var misses := MissRecord.new()


## The share of an earlier record that still counts after [param elapsed] more seconds.
static func kept_share(elapsed: float, half_life: float) -> float:
	return pow(0.5, elapsed / half_life)


## Fades the earlier record by half per [param half_life] seconds, then counts [param elapsed] more.
func record_time(elapsed: float, half_life: float) -> void:
	var kept: float = kept_share(elapsed, half_life)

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


## Records a save at Unix time [param now], keeping the later time when the clock has moved back.
func record_save(now: float) -> void:
	saved_at = maxf(saved_at, now)


## True once a save has recorded its time.
func has_saved() -> bool:
	return saved_at > 0.0


## Seconds from the latest save to Unix time [param now], zero until the clock passes that save.
func seconds_since_save(now: float) -> float:
	return maxf(now - saved_at, 0.0)


## Empty, since play time changes every frame and is saved along with other progress.
func progress() -> Dictionary:
	return {}


## Forgets every measurement.
func clear() -> void:
	soul_earned = 0.0
	seconds_played = 0.0
	saved_at = 0.0
	misses.clear()


## Writes the measurements as plain data.
func to_save_dict() -> Dictionary:
	return {
		"soul_earned": soul_earned,
		"seconds_played": seconds_played,
		"saved_at": saved_at,
		"misses": misses.to_save_dict(),
	}


## Restores the measurements, reading an absent key as nothing recorded.
func apply_save_dict(data: Dictionary) -> void:
	soul_earned = read_float(data, "soul_earned")
	seconds_played = read_float(data, "seconds_played")
	saved_at = read_float(data, "saved_at")
	misses.apply_save_dict(read_dict(data, "misses"))
