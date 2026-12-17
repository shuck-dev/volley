## The opening rows of a playtest recording.

class_name PlaytestSnapshot
extends RefCounted


## The engine, system and window size.
static func session(window_size: Vector2i) -> String:
	return (
		"godot=%s os=%s locale=%s window=%dx%d"
		% [
			Engine.get_version_info().string,
			OS.get_name(),
			OS.get_locale(),
			window_size.x,
			window_size.y,
		]
	)


## Each owned upgrade as a key and level pair, separated by spaces.
static func upgrades() -> String:
	var levels: PackedStringArray = []

	for upgrade_key: StringName in SaveManager.upgrades.levels:
		levels.append("%s=%d" % [upgrade_key, SaveManager.upgrades.levels[upgrade_key]])

	return " ".join(levels)


## Each placement holding balls as its name and the ball keys joined with bars.
static func ball_placements() -> String:
	var placements: PackedStringArray = []

	for placement: Placement.Location in Placement.Location.values():
		var keys := BallManager.get_balls_in(placement)

		if keys.is_empty():
			continue

		placements.append("%s=%s" % [Placement.Location.find_key(placement), "|".join(keys)])

	return " ".join(placements)
