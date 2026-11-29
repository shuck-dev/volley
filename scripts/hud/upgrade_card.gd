class_name UpgradeCard
extends Control

@export var upgrade: UpgradeDefinition
@export var name_label: Label
@export var level_label: Label
@export var buy_button: Button

var _upgrade_manager: UpgradeManager
var _ball_manager: BallManager


func _ready() -> void:
	if _upgrade_manager == null:
		_upgrade_manager = UpgradeManager

	if _ball_manager == null:
		_ball_manager = BallManager

	_upgrade_manager.upgrade_level_changed.connect(_refresh.unbind(2))
	_ball_manager.soul_balance_changed.connect(_refresh.unbind(1))
	buy_button.pressed.connect(_on_buy_pressed)

	name_label.text = upgrade.display_name
	_refresh()


func _refresh() -> void:
	var level: int = _upgrade_manager.get_level(upgrade.key)
	level_label.text = "%d / %d" % [level, upgrade.get_max_level()]
	buy_button.text = _buy_button_text()
	buy_button.disabled = not _upgrade_manager.can_buy(upgrade.key)


func _buy_button_text() -> String:
	if _upgrade_manager.is_maxed(upgrade.key):
		return "Max"

	if not _upgrade_manager.is_unlocked(upgrade.key):
		return "Locked"

	return "Buy %d" % _upgrade_manager.get_next_cost(upgrade.key)


func _on_buy_pressed() -> void:
	_upgrade_manager.buy(upgrade.key)
