## Puts the saved balls back where they belong when the game opens.

class_name SavedBallLoader
extends RefCounted

## Gap between the centres of balls set down side by side, just over a ball's width.
const SPREAD_GAP := 24.0

## How many balls lie side by side before the next row.
const SPREAD_COLUMNS := 3

## The widest gap between balls coming back into play, so they reach Sam in turn.
const SERVE_GAP_MAX := 160.0


## Brings back every ball saved on the court or in the venue.
static func load_balls(court: Court) -> void:
	var in_play: Array[String] = BallManager.get_balls_in(Placement.Location.ON_COURT)

	# A new save's court loads before any play, so its starting balls wait for the player.
	if SaveManager.is_new_save:
		_stack(in_play, court.starting_ball_point())

		return

	# Grabbing a loose ball stores it and drops its spot, so a save made mid-grab keeps it stored.
	var beside_sam: Array[String] = BallManager.get_balls_in(Placement.Location.STORED)
	var loose: Array[String] = BallManager.get_balls_in(Placement.Location.LOOSE_IN_VENUE)

	# Without autoplay, nobody would be ready to hit a ball already in play.
	if UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY):
		_bring_into_play(in_play, court)
	else:
		beside_sam = in_play + beside_sam

	if UpgradeManager.does_dog_refill_feeder():
		_load_into_feeder(beside_sam + loose)
	elif UpgradeManager.is_owned(UpgradeManager.FETCHER_DOG_KEY):
		_stack(beside_sam + loose, BallTracker.get_ball_drop_point())
	else:
		_stack(beside_sam, BallTracker.get_ball_drop_point())
		_rest_where_left(loose, court.missed_ball_point())


## Where the ball at [param index] lies when balls are spread in rows around [param centre].
static func spread_position(centre: Vector2, index: int, count: int) -> Vector2:
	var row: int = floori(float(index) / SPREAD_COLUMNS)
	var column: int = index % SPREAD_COLUMNS
	var columns_in_row: int = mini(count - row * SPREAD_COLUMNS, SPREAD_COLUMNS)
	var columns_from_centre: float = column - (columns_in_row - 1) * 0.5

	return centre + Vector2(columns_from_centre, -row) * SPREAD_GAP


# Serves head for the wall, so a ball further from it comes back to Sam later.
static func _bring_into_play(keys: Array[String], court: Court) -> void:
	var first_position: Vector2 = court.returning_ball_spawn.global_position
	var distance_to_sam: float = first_position.x - court.player_spawn.global_position.x
	var gap: float = minf(SERVE_GAP_MAX, distance_to_sam / maxi(keys.size(), 1))

	for index in keys.size():
		var position: Vector2 = first_position + Vector2.LEFT * gap * index

		BallTracker.bring_into_play(keys[index], position, BallManager.get_serve_velocity())


static func _load_into_feeder(keys: Array[String]) -> void:
	for key in keys:
		BallManager.load_into_feeder(key)


static func _stack(keys: Array[String], bottom: Vector2) -> void:
	for stack_index in keys.size():
		_rest_at(keys[stack_index], BallTracker.stack_position(bottom, stack_index))


# A ball missed while the game was closed, or still rolling as it closed, has no spot of its own.
static func _rest_where_left(keys: Array[String], missed_ball_point: Vector2) -> void:
	var unplaced: Array[String] = []

	for key in keys:
		if BallManager.has_venue_position(key):
			_rest_at(key, BallManager.get_venue_position(key))
		else:
			unplaced.append(key)

	for index in unplaced.size():
		_rest_at(unplaced[index], spread_position(missed_ball_point, index, unplaced.size()))


static func _rest_at(key: String, position: Vector2) -> void:
	BallManager.mark_loose_in_venue(key, position)
	BallTracker.release_into_rest(key, position, Vector2.ZERO)
