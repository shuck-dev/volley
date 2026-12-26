## What was in play at the last save, so the time since can be paid for.

class_name SessionState
extends SaveSlice

## Unix time of the last save, in seconds.
var saved_at := 0.0

var autoplay_enabled := false

## How many of the player's balls were in play.
var balls_in_play := 0


## Forgets the last session, leaving nothing to pay for.
func clear() -> void:
	saved_at = 0.0
	autoplay_enabled = false
	balls_in_play = 0


## Writes the session as plain data.
func to_save_dict() -> Dictionary:
	return {
		"saved_at": saved_at,
		"autoplay_enabled": autoplay_enabled,
		"balls_in_play": balls_in_play,
	}


## Restores the session, reading an absent key as nothing in play.
func apply_save_dict(data: Dictionary) -> void:
	saved_at = read_float(data, "saved_at")
	autoplay_enabled = read_bool(data, "autoplay_enabled")
	balls_in_play = read_int(data, "balls_in_play")
