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

		if (
			not definition.placeholder
			and definition.level_values.size() != definition.get_max_level()
		):
			push_error(
				(
					"Upgrade %s has %d level_values for %d levels"
					% [definition.key, definition.level_values.size(), definition.get_max_level()]
				)
			)


func get_level(upgrade_key: StringName) -> int:
	return SaveManager.upgrades.levels.get(upgrade_key, 0)


func is_maxed(upgrade_key: StringName) -> bool:
	return get_level(upgrade_key) >= definitions[upgrade_key].get_max_level()


func is_unlocked(upgrade_key: StringName) -> bool:
	var definition := definitions[upgrade_key]

	if definition.placeholder:
		return false

	var required := definition.required_upgrade

	return required == &"" or get_level(required) > 0


func get_next_cost(upgrade_key: StringName) -> int:
	return definitions[upgrade_key].level_costs[get_level(upgrade_key)]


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


## The amount the upgrade adds to its base stat at the current level.
func get_bonus(upgrade_key: StringName) -> float:
	var level := get_level(upgrade_key)

	if level == 0:
		return 0.0

	var values := definitions[upgrade_key].level_values

	if level > values.size():
		return 0.0

	return values[level - 1]
