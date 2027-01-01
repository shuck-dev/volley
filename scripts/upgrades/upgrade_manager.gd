extends Node

## Buys upgrades and reports their levels and bonuses.

signal upgrade_level_changed(upgrade_key: StringName, level: int)

## Emitted when a hidden upgrade first shows on the board.
signal upgrade_revealed(upgrade_key: StringName)

const FEEDER_KEY: StringName = &"feeder"
const FETCHER_DOG_KEY: StringName = &"fetcher_dog"
const FEEDER_CAPACITY_KEY: StringName = &"feeder_capacity"
const DOG_SPEED_KEY: StringName = &"dog_speed"
const DOG_CAPACITY_KEY: StringName = &"dog_capacity"
const AUTOPLAY_KEY: StringName = &"autoplay"
const AUTOPLAY_SPEED_KEY: StringName = &"autoplay_speed"
const SHOP_COPIES_KEY: StringName = &"shop_copies"
const BALL_LEVITATION_KEY: StringName = &"ball_levitation"
const FEED_RATE_KEY: StringName = &"feed_rate"
const PLUCK_KEY: StringName = &"pluck"
const PLUCK_CAPACITY_KEY: StringName = &"pluck_capacity"

const CONSOLIDATION_AMOUNT_KEY: StringName = &"consolidation_amount"
const MULTIPLIER_CAP_KEY: StringName = &"multiplier_cap"
const SHOP_KEY: StringName = &"shop"
const SCOREBOARD_DIGITS_KEY: StringName = &"scoreboard_digits"
const PERSONAL_BEST_KEY: StringName = &"personal_best_readout"

const _DEFINITION_PATHS: Array[String] = [
	"res://resources/upgrades/soul_economy/consolidation_amount.tres",
	"res://resources/upgrades/soul_economy/multiplier_cap.tres",
	"res://resources/upgrades/kit/shop.tres",
	"res://resources/upgrades/soul_economy/consolidation_amount_2.tres",
	"res://resources/upgrades/soul_economy/multiplier_cap_2.tres",
	"res://resources/upgrades/soul_economy/multiplier_cap_3.tres",
	"res://resources/upgrades/soul_economy/multiplier_cap_4.tres",
	"res://resources/upgrades/sam/movement_speed.tres",
	"res://resources/upgrades/sam/return_angle.tres",
	"res://resources/upgrades/kit/kit_size.tres",
	"res://resources/upgrades/scoreboard/volley_count_readout.tres",
	"res://resources/upgrades/scoreboard/scoreboard_digits.tres",
	"res://resources/upgrades/scoreboard/scoreboard_digits_2.tres",
	"res://resources/upgrades/scoreboard/scoreboard_digits_3.tres",
	"res://resources/upgrades/scoreboard/personal_best_readout.tres",
	"res://resources/upgrades/automation/feeder.tres",
	"res://resources/upgrades/automation/feeder_capacity.tres",
	"res://resources/upgrades/automation/fetcher_dog.tres",
	"res://resources/upgrades/automation/dog_speed.tres",
	"res://resources/upgrades/automation/dog_capacity.tres",
	"res://resources/upgrades/automation/autoplay.tres",
	"res://resources/upgrades/automation/autoplay_speed.tres",
	"res://resources/upgrades/kit/shop_copies.tres",
	"res://resources/upgrades/sam/ball_levitation.tres",
	"res://resources/upgrades/sam/ball_levitation_2.tres",
	"res://resources/upgrades/sam/ball_levitation_3.tres",
	"res://resources/upgrades/automation/feed_rate.tres",
	"res://resources/upgrades/hand/pluck.tres",
	"res://resources/upgrades/hand/pluck_capacity.tres",
	"res://resources/upgrades/hand/pluck_capacity_2.tres",
]

var definitions: Dictionary[StringName, UpgradeDefinition] = {}

# Nested typed collections are unsupported, so each value is a plain Array, godot-proposals#12224.
var _continuations_by_line: Dictionary[StringName, Array] = {}


func _ready() -> void:
	for path in _DEFINITION_PATHS:
		var definition: UpgradeDefinition = load(path)

		assert(
			definition.get_max_level() <= UpgradeDefinition.MAX_LEVELS,
			"%s has too many levels for one card, split it with continues_upgrade" % definition.key
		)

		definitions[definition.key] = definition

		if definition.is_continuation():
			var line: Array = _continuations_by_line.get_or_add(definition.continues_upgrade, [])
			line.append(definition.key)


## Returns the level owned, zero when the upgrade is unbought.
func get_level(upgrade_key: StringName) -> int:
	return SaveManager.upgrades.levels.get(upgrade_key, 0)


## Whether at least one level of the upgrade is owned.
func is_owned(upgrade_key: StringName) -> bool:
	return get_level(upgrade_key) > 0


## Whether the player owns the dog and a feeder for it to bring balls back to.
func does_dog_refill_feeder() -> bool:
	return is_owned(FETCHER_DOG_KEY) and is_owned(FEEDER_KEY)


## The upgrades that stand a scene in the venue, in definition order.
func item_definitions() -> Array[UpgradeDefinition]:
	var items: Array[UpgradeDefinition] = []

	for definition: UpgradeDefinition in definitions.values():
		if definition.scene != null:
			items.append(definition)

	return items


## The owned upgrades that stand a scene in the venue, in definition order.
func owned_item_definitions() -> Array[UpgradeDefinition]:
	return item_definitions().filter(
		func(definition: UpgradeDefinition) -> bool: return is_owned(definition.key)
	)


## Whether the upgrade is at its last level.
func is_maxed(upgrade_key: StringName) -> bool:
	return definitions[upgrade_key].is_maxed_at(get_level(upgrade_key))


## Whether the upgrade shows on the board.
func is_revealed(upgrade_key: StringName) -> bool:
	return not definitions[upgrade_key].is_hidden or upgrade_key in SaveManager.upgrades.revealed


## Shows a hidden upgrade on the board from now on.
func reveal(upgrade_key: StringName) -> void:
	if upgrade_key in SaveManager.upgrades.revealed:
		return

	SaveManager.upgrades.revealed.append(upgrade_key)

	upgrade_revealed.emit(upgrade_key)


## Whether the upgrade's requirement is owned.
func is_unlocked(upgrade_key: StringName) -> bool:
	var definition := definitions[upgrade_key]

	return definition.is_unlocked_by(_unlock_level(definition))


## The soul cost of the upgrade's next level.
func get_next_cost(upgrade_key: StringName) -> int:
	return definitions[upgrade_key].get_next_cost_at(get_level(upgrade_key))


## Whether the player can buy the upgrade's next level now.
func can_buy(upgrade_key: StringName) -> bool:
	var definition := definitions[upgrade_key]

	if not is_revealed(upgrade_key):
		return false

	return definition.can_buy_at(
		get_level(upgrade_key), _unlock_level(definition), EconomyManager.get_soul_balance()
	)


## Spends soul on the next level and announces it, returning whether the purchase went through.
func buy(upgrade_key: StringName) -> bool:
	if not can_buy(upgrade_key):
		return false

	var cost := get_next_cost(upgrade_key)
	var new_level := get_level(upgrade_key) + 1

	SaveManager.upgrades.levels[upgrade_key] = new_level
	EconomyManager.subtract_soul(cost)

	upgrade_level_changed.emit(upgrade_key, new_level)

	return true


## The level the player owns, or null when none is owned.
func get_owned_level(upgrade_key: StringName) -> UpgradeLevel:
	return definitions[upgrade_key].get_owned_level_at(get_level(upgrade_key))


## The amount the upgrade's line adds to its base stat, its continuation cards included.
func get_bonus(upgrade_key: StringName) -> float:
	var bonus := _node_bonus(upgrade_key)

	for continuation_key: StringName in _continuations_by_line.get(upgrade_key, []):
		bonus += _node_bonus(continuation_key)

	return bonus


func _node_bonus(upgrade_key: StringName) -> float:
	var owned_level := get_owned_level(upgrade_key)

	if owned_level == null:
		return 0.0

	return owned_level.total_bonus


# A continuation card opens once the card it continues is maxed, so lower levels count as none.
func _unlock_level(definition: UpgradeDefinition) -> int:
	var required_level := get_level(definition.required_upgrade)

	if not definition.is_continuation() or is_maxed(definition.required_upgrade):
		return required_level

	return 0
