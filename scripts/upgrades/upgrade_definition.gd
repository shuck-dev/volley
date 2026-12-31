## An upgrade as one card on the board.

class_name UpgradeDefinition
extends Resource

## The most levels one card holds, past which the line runs on in a continuation card.
const MAX_LEVELS := 3

## Identifies the upgrade in saves.
@export var key: StringName

## The upgrade's name as the player reads it.
@export var display_name: String

## Text with [code]{per_level}[/code] and [code]{top}[/code] filled from [member stat_base_value].
@export_multiline var description: String

## Icon uid unless the owned level sets one, loaded on demand so a missing file cannot break it.
@export_file("*.png") var icon_uid: String

@export_group("Levels")
## The stat the level values act on, where zero leaves the text as written.
@export var stat_base_value := 0.0

## At most [constant MAX_LEVELS], with more levels on a card that sets [member continues_upgrade].
@export var levels: Array[UpgradeLevel] = []

@export_group("Unlock")
## Must be owned at level one or more before this upgrade can be bought, empty for the root.
@export var required_upgrade: StringName

## The line this card extends, while [member required_upgrade] names the card before it.
@export var continues_upgrade: StringName

## Kept off the board until play reveals it.
@export var is_hidden := false

@export_group("Venue")
## Stood in the venue once the upgrade is owned, empty for an upgrade that only changes a stat.
@export var scene: PackedScene


## The highest level that can be bought, one per entry in its levels.
func get_max_level() -> int:
	return levels.size()


## Whether an owned level has reached the last one.
func is_maxed_at(owned_level: int) -> bool:
	return owned_level >= get_max_level()


## Whether this card extends another line rather than starting its own.
func is_continuation() -> bool:
	return continues_upgrade != &""


## Whether owning the required upgrade at [param required_level] opens this one.
func is_unlocked_by(required_level: int) -> bool:
	return required_upgrade == &"" or required_level > 0


## The soul cost of the level after [param owned_level].
func get_next_cost_at(owned_level: int) -> int:
	return levels[owned_level].cost


## Whether the next level can be bought from [param owned_level] with the given soul balance.
func can_buy_at(owned_level: int, required_level: int, soul_balance: int) -> bool:
	if not is_unlocked_by(required_level) or is_maxed_at(owned_level):
		return false

	return soul_balance >= get_next_cost_at(owned_level)


## The level resource for [param owned_level], or null when none is owned.
func get_owned_level_at(owned_level: int) -> UpgradeLevel:
	# A save can hold more levels than an upgrade has after a rebalance cuts some.
	var capped_level := mini(owned_level, levels.size())

	if capped_level == 0:
		return null

	return levels[capped_level - 1]


## The icon's uid at [param owned_level], which is the card's own unless that level sets one.
func get_icon_uid_at(owned_level: int) -> String:
	var level := get_owned_level_at(owned_level)

	if level == null or level.icon_uid.is_empty():
		return icon_uid

	return level.icon_uid


## The card text with its percentages filled in, assuming the levels scale linearly.
func format_description() -> String:
	if not _uses_percentages():
		return description

	assert(
		stat_base_value > 0.0 and not levels.is_empty(),
		"%s needs stat_base_value and levels for a percentage description" % key
	)

	if stat_base_value <= 0.0 or levels.is_empty():
		return description

	var per_level := roundi(_percent_of(_first_step()))
	var top := roundi(_percent_of(levels[-1].total_bonus))

	return description.format({"per_level": per_level, "top": top})


func _uses_percentages() -> bool:
	return description.contains("{per_level}") or description.contains("{top}")


func _first_step() -> float:
	if levels.size() < 2:
		return levels[0].total_bonus

	var step := levels[1].total_bonus
	step -= levels[0].total_bonus

	return step


func _percent_of(value: float) -> float:
	return value / stat_base_value * 100.0
