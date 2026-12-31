## The saved levels, places and positions of the player's balls.

class_name BallState
extends SaveSlice

var ball_levels: Dictionary[String, int] = {}

## Placement enum per owned ball.
var ball_placement: Dictionary[String, int] = {}

## Slot index per ball, meaningful only while [constant Placement.IN_KIT] (kit slot).
var ball_slot: Dictionary[String, int] = {}

## World position per ball, meaningful only while [constant Placement.LOOSE_IN_VENUE].
var ball_venue_position: Dictionary[String, Vector2] = {}


## Leaves no ball owned, placed or positioned.
func clear() -> void:
	ball_levels = {}
	ball_placement = {}
	ball_slot = {}
	ball_venue_position = {}


## Stores [param position] for [param ball_key], or clears it when null.
func record_venue_position(ball_key: String, position: Variant) -> void:
	if position == null:
		ball_venue_position.erase(ball_key)

		return

	ball_venue_position[ball_key] = position


## Writes the balls as plain data, each venue position as an x and y pair.
func to_save_dict() -> Dictionary:
	return {
		"ball_levels": ball_levels,
		"ball_placement": ball_placement,
		"ball_slot": ball_slot,
		"ball_venue_position": _serialise_positions(ball_venue_position),
	}


## Restores the balls from the data, skipping malformed venue positions and defaulting absent keys.
func apply_save_dict(data: Dictionary) -> void:
	ball_levels = _to_typed_int_dict(read_dict(data, "ball_levels"))
	ball_placement = _to_typed_int_dict(read_dict(data, "ball_placement"))
	ball_slot = _to_typed_int_dict(read_dict(data, "ball_slot"))
	ball_venue_position = _parse_positions(read_dict(data, "ball_venue_position"))


static func _to_typed_int_dict(raw: Dictionary) -> Dictionary[String, int]:
	var typed: Dictionary[String, int] = {}
	typed.assign(raw)

	return typed


# Vector2 nested as {"x", "y"} floats so stringify and parse round-trip exactly.
static func _serialise_positions(positions: Dictionary[String, Vector2]) -> Dictionary:
	var raw: Dictionary = {}

	for key: String in positions:
		var ball_position: Vector2 = positions[key]
		raw[key] = {"x": ball_position.x, "y": ball_position.y}

	return raw


static func _parse_positions(raw: Dictionary) -> Dictionary[String, Vector2]:
	var typed: Dictionary[String, Vector2] = {}

	for key: String in raw:
		var entry: Variant = raw[key]

		if not entry is Dictionary:
			continue

		var dict: Dictionary = entry
		var position := Vector2(read_float(dict, "x"), read_float(dict, "y"))

		typed[key] = position

	return typed
