extends Node

signal upgrade_level_changed(upgrade_key: StringName, level: int)

const _DEFINITION_PATHS: Array[String] = [
	"res://resources/upgrades/movement_speed.tres",
	"res://resources/upgrades/return_angle.tres",
	"res://resources/upgrades/bend.tres",
	"res://resources/upgrades/placeholder_1.tres",
	"res://resources/upgrades/placeholder_2.tres",
	"res://resources/upgrades/placeholder_3.tres",
	"res://resources/upgrades/placeholder_4.tres",
	"res://resources/upgrades/placeholder_5.tres",
	"res://resources/upgrades/placeholder_6.tres",
]

var definitions: Dictionary[StringName, UpgradeDefinition] = {}


func _ready() -> void:
	for path in _DEFINITION_PATHS:
		var definition: UpgradeDefinition = load(path)
		definitions[definition.key] = definition


func get_level(upgrade_key: StringName) -> int:
	return SaveManager.upgrades.levels.get(upgrade_key, 0)


func is_maxed(upgrade_key: StringName) -> bool:
	return get_level(upgrade_key) >= definitions[upgrade_key].get_max_level()


func is_unlocked(upgrade_key: StringName) -> bool:
	var definition := definitions[upgrade_key]

	if definition.placeholder:
		return false

	var required := definition.required_upgrade

	if required != &"" and get_level(required) == 0:
		return false

	return not definition.requires_partner or has_partner()


func has_partner() -> bool:
	return ProgressionManager.is_partner_unlocked(SaveManager.partners.active_partner)


func get_next_cost(upgrade_key: StringName) -> int:
	return definitions[upgrade_key].levels[get_level(upgrade_key)].cost


func can_buy(upgrade_key: StringName) -> bool:
	if not is_unlocked(upgrade_key) or is_maxed(upgrade_key):
		return false

	return BallManager.get_soul_balance() >= get_next_cost(upgrade_key)


func buy(upgrade_key: StringName) -> bool:
	if not can_buy(upgrade_key):
		return false

	var cost := get_next_cost(upgrade_key)
	var new_level := get_level(upgrade_key) + 1

	SaveManager.upgrades.levels[upgrade_key] = new_level
	BallManager.subtract_soul(cost)

	upgrade_level_changed.emit(upgrade_key, new_level)

	SaveManager.save()

	return true


func get_owned_level(upgrade_key: StringName) -> UpgradeLevel:
	var levels := definitions[upgrade_key].levels

	# A save can hold more levels than an upgrade has after a rebalance cuts some.
	var level := mini(get_level(upgrade_key), levels.size())

	if level == 0:
		return null

	return levels[level - 1]


## The amount the upgrade adds to its base stat at the current level.
func get_bonus(upgrade_key: StringName) -> float:
	var owned_level := get_owned_level(upgrade_key)

	if owned_level == null:
		return 0.0

	return owned_level.value
