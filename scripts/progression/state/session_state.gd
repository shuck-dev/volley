## What was in play at the last save, so play between sessions can carry on from there.

class_name SessionState
extends SaveSlice

## Unix time of the last save, in seconds.
var saved_at := 0.0

var autoplay_enabled := false

var has_partner := false

## Hits made so far in the volley under way.
var volley_count := 0

## How far a ball flies between Sam and whatever returns it, in pixels.
var flight_distance := 0.0

## Seconds between the feeder's serves, or zero with no feeder.
var serve_interval := 0.0

## Seconds left before the feeder's next serve, zero once it is due.
var seconds_to_serve := 0.0

## Each ball in play mapped to its rally, as [method BallRally.to_save_dict] writes it.
var rallies: Dictionary[String, Dictionary] = {}


## Forgets the last session, leaving nothing to play out.
func clear() -> void:
	saved_at = 0.0
	autoplay_enabled = false
	has_partner = false
	volley_count = 0
	flight_distance = 0.0
	serve_interval = 0.0
	seconds_to_serve = 0.0
	rallies = {}


## Writes the session as plain data.
func to_save_dict() -> Dictionary:
	return {
		"saved_at": saved_at,
		"autoplay_enabled": autoplay_enabled,
		"has_partner": has_partner,
		"volley_count": volley_count,
		"flight_distance": flight_distance,
		"serve_interval": serve_interval,
		"seconds_to_serve": seconds_to_serve,
		"rallies": rallies,
	}


## Restores the session, skipping malformed rallies and reading an absent key as nothing in play.
func apply_save_dict(data: Dictionary) -> void:
	saved_at = read_float(data, "saved_at")
	autoplay_enabled = read_bool(data, "autoplay_enabled")
	has_partner = read_bool(data, "has_partner")
	volley_count = read_int(data, "volley_count")
	flight_distance = read_float(data, "flight_distance")
	serve_interval = read_float(data, "serve_interval")
	seconds_to_serve = read_float(data, "seconds_to_serve")
	rallies = {}

	var saved_rallies: Dictionary = read_dict(data, "rallies")

	for ball_key: String in saved_rallies:
		var saved_rally: Variant = saved_rallies[ball_key]

		if saved_rally is Dictionary:
			rallies[ball_key] = saved_rally
