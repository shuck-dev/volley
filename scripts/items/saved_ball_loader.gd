## Puts the saved balls back where they belong when the game opens.

class_name SavedBallLoader
extends RefCounted


## Brings back every ball left on the court or in the venue.
static func load_balls(starting_ball_point: Vector2) -> void:
	var stacked_keys: Array[String] = BallManager.get_balls_in(Placement.Location.ON_COURT)
	var loose_keys: Array[String] = BallManager.get_balls_in(Placement.Location.LOOSE_IN_VENUE)

	# Grabbing a loose ball stores it and drops its spot, so a save made mid-grab keeps it stored.
	stacked_keys.append_array(BallManager.get_balls_in(Placement.Location.STORED))

	# A new save's court loads before any play, so only starting balls are on it.
	var stack_bottom: Vector2 = (
		starting_ball_point if SaveManager.is_new_save else BallTracker.get_ball_drop_point()
	)

	if UpgradeManager.does_dog_refill_feeder():
		_load_into_feeder(stacked_keys + loose_keys)
	elif UpgradeManager.is_owned(UpgradeManager.FETCHER_DOG_KEY):
		_stack(stacked_keys + loose_keys, stack_bottom)
	else:
		_stack(stacked_keys, stack_bottom)
		_rest_where_left(loose_keys)


static func _load_into_feeder(keys: Array[String]) -> void:
	for key in keys:
		BallManager.load_into_feeder(key)


static func _stack(keys: Array[String], bottom: Vector2) -> void:
	for stack_index in keys.size():
		var key: String = keys[stack_index]
		var position: Vector2 = BallTracker.stack_position(bottom, stack_index)

		BallManager.mark_loose_in_venue(key, position)
		BallTracker.release_into_rest(key, position, Vector2.ZERO)


static func _rest_where_left(keys: Array[String]) -> void:
	var fallback: Vector2 = BallTracker.get_ball_drop_point()

	for key in keys:
		var position: Vector2 = BallManager.get_venue_position(key, fallback)

		BallTracker.release_into_rest(key, position, Vector2.ZERO)
