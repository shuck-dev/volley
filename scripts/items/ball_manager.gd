extends Node

signal item_level_changed(ball_key: String)
signal item_placement_changed(ball_key: String, placement: Placement.Location)

## Emitted after any state mutation (level, placement, initial load) so consumers read one signal.
signal state_changed

const _ITEM_PATHS: Array[String] = [
	"res://resources/items/old_ball.tres",
	"res://resources/items/standard_ball.tres",
	"res://resources/items/cadence_ball.tres",
	"res://resources/items/goop_ball.tres",
	"res://resources/items/cheater_ball.tres",
	"res://resources/items/comeback_ball.tres",
]

## Loaded in _ready, not preloaded, because a preload is a parse-time cycle the web export rejects.
var items: Array[BallDefinition] = []

var _state: BallState


func _ready() -> void:
	if items.is_empty():
		for path in _ITEM_PATHS:
			items.append(load(path))

	if _state == null:
		_state = SaveManager.items

	_register_existing_items()

	state_changed.emit()


## Default launch velocity for a ball that lacks a player-supplied gesture.
func get_default_ball_launch_velocity() -> Vector2:
	var min_speed: float = GameRules.base.ball_speed_min

	return Vector2(min_speed, min_speed * 0.5).normalized() * min_speed


## Returns current level of an item (0 if not owned).
func get_level(ball_key: String) -> int:
	if _state.ball_levels.has(ball_key):
		return _state.ball_levels[ball_key]

	var base := _base_key(ball_key)

	if base != ball_key:
		return 0

	var item_def := _get_item(ball_key)

	if item_def == null:
		return 0

	var max_level := 0

	for key in _state.ball_levels:
		if BallKey.is_instance(ball_key, key):
			max_level = maxi(max_level, _state.ball_levels[key])

	return maxi(max_level, get_owned_count(ball_key))


# Asserts a placement was recorded, defaulting to loose in the venue.
func _get_placement(ball_key: String) -> Placement.Location:
	assert(
		_state.ball_placement.has(ball_key), "BallManager: no placement recorded for %s" % ball_key
	)

	return _state.ball_placement.get(ball_key, Placement.Location.LOOSE_IN_VENUE)


## Returns the current placement: one of STORED, ON_COURT, LOOSE_IN_VENUE, IN_KIT or IN_FEEDER.
func get_placement(ball_key: String) -> Placement.Location:
	return _get_placement(ball_key)


## True when the item's placement is LOOSE_IN_VENUE.
func is_loose_in_venue(ball_key: String) -> bool:
	return _state.ball_placement.get(ball_key, -1) == Placement.Location.LOOSE_IN_VENUE


## Marks an owned item as loose-in-venue at `position` (null leaves it unrecorded), idempotently.
func mark_loose_in_venue(ball_key: String, position: Variant = null) -> void:
	if is_loose_in_venue(ball_key):
		if position != null:
			_state.record_venue_position(ball_key, position)

		return

	_set_item_placement(ball_key, Placement.Location.LOOSE_IN_VENUE, position)


## Clears the loose-in-venue state, returning the item to STORED idempotently.
func clear_loose_in_venue(ball_key: String) -> void:
	if not is_loose_in_venue(ball_key):
		return

	_set_item_placement(ball_key, Placement.Location.STORED)


## True when an item is currently placed on the court, false when stored or loose in venue.
func is_on_court(ball_key: String) -> bool:
	return _get_placement(ball_key) == Placement.Location.ON_COURT


## Where a loose ball was left, or `fallback` if it has no recorded spot.
func get_venue_position(ball_key: String, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	return _state.ball_venue_position.get(ball_key, fallback)


## Loads an owned item into the feeder, false if unowned.
func load_into_feeder(ball_key: String) -> bool:
	if get_level(ball_key) <= 0:
		return false

	_set_item_placement(ball_key, Placement.Location.IN_FEEDER)

	return true


## Returns owned balls with `placement`.
func get_balls_in(placement: Placement.Location) -> Array[String]:
	var result: Array[String] = []

	for key in _state.ball_levels:
		if _state.ball_levels[key] <= 0:
			continue

		if _get_placement(key) != placement:
			continue

		if _get_item(key) != null:
			result.append(key)

	return result


## The owned item occupying `slot_index`, or "" when that Kit slot is empty.
func get_ball_in_kit_slot(slot_index: int) -> String:
	for key: String in get_balls_in(Placement.Location.IN_KIT):
		if _state.ball_slot.get(key, -1) == slot_index:
			return key

	return ""


## Sets a ball to on court, starting its effects.
func activate(ball_key: String) -> bool:
	if get_level(ball_key) <= 0:
		return false

	_set_item_placement(ball_key, Placement.Location.ON_COURT)

	return true


## Moves an owned item into a Kit slot, returning false if unowned or the slot holds another item.
func add_to_kit(ball_key: String, slot_index: int) -> bool:
	if get_level(ball_key) <= 0:
		return false

	var occupant: String = get_ball_in_kit_slot(slot_index)

	if occupant != "" and occupant != ball_key:
		return false

	_set_item_placement(ball_key, Placement.Location.IN_KIT, Vector2.ZERO, slot_index)

	return true


## Moves an owned item from the Ball Kit back to STORED, false if unowned.
func remove_from_kit(ball_key: String) -> bool:
	if get_level(ball_key) <= 0:
		return false

	_set_item_placement(ball_key, Placement.Location.STORED)

	return true


func _register_existing_items() -> void:
	for key in _state.ball_levels:
		if _state.ball_levels[key] <= 0:
			continue

		var item := _get_item(key)

		if item == null:
			continue

		if not _state.ball_placement.has(key):
			mark_loose_in_venue(key)

		SaveManager.save()


## Grants a copy of the ball and returns its new instance key, or empty if the kind is unknown.
func take(ball_key: String) -> String:
	var item := _get_item(ball_key)

	if item == null:
		return ""

	var instance_key: String = generate_instance_key(ball_key)
	_register_instance(instance_key)

	return instance_key


## Undoes a `take`, for a purchase handed back to the shop.
func give_back(instance_key: String) -> void:
	if not _state.ball_levels.has(instance_key):
		return

	_state.ball_levels.erase(instance_key)
	_state.ball_placement.erase(instance_key)
	_state.ball_slot.erase(instance_key)
	_state.ball_venue_position.erase(instance_key)

	item_level_changed.emit(instance_key)
	state_changed.emit()

	SaveManager.save()


# Sets `ball_key`'s placement, owning and clearing whichever payload field (slot/position) applies.
func _set_item_placement(
	ball_key: String,
	placement: Placement.Location,
	venue_position: Variant = null,
	slot_index: int = -1
) -> void:
	var previous: int = _state.ball_placement.get(ball_key, -1)

	_state.ball_placement[ball_key] = placement
	_state.ball_venue_position.erase(ball_key)
	_state.ball_slot.erase(ball_key)

	if placement == Placement.Location.IN_KIT:
		_state.ball_slot[ball_key] = slot_index
	elif placement == Placement.Location.LOOSE_IN_VENUE:
		_state.record_venue_position(ball_key, venue_position)

	state_changed.emit()

	if previous == placement:
		return

	item_placement_changed.emit(ball_key, placement)


func _base_key(ball_key: String) -> String:
	var base := BallKey.base_key(ball_key)

	if base == ball_key:
		return ball_key

	for item: BallDefinition in items:
		if item.key == base:
			return base

	return ball_key


func get_owned_count(base_key: String) -> int:
	var count := 0

	for key in _state.ball_levels:
		if BallKey.is_instance(base_key, key) and _state.ball_levels[key] > 0:
			count += 1
		elif key == base_key and _state.ball_levels[key] > 0:
			count += 1

	return count


## Mints a key without recording it, avoiding the issued-but-unregistered `reserved` keys.
func generate_instance_key(base_key: String, reserved: Dictionary = {}) -> String:
	if reserved.is_empty():
		return BallKey.generate(base_key, _state.ball_levels)

	var issued: Dictionary = _state.ball_levels.duplicate()
	issued.merge(reserved)

	return BallKey.generate(base_key, issued)


func _register_instance(ball_key: String) -> void:
	_state.ball_levels[ball_key] = 1
	mark_loose_in_venue(ball_key)

	item_level_changed.emit(ball_key)

	SaveManager.save()


# Looks up the definition for the key's base key, null when no item matches.
func _get_item(ball_key: String) -> BallDefinition:
	var base_key := _base_key(ball_key)

	for item: BallDefinition in items:
		if item.key == base_key:
			return item

	return null


## Same as `_get_item` but asserts non-null.
func get_item(ball_key: String) -> BallDefinition:
	var item := _get_item(ball_key)

	assert(item != null, "BallManager: expected a known item for key: %s" % ball_key)

	return item
