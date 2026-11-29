class_name UpgradeCard
extends Control

@export var upgrade: UpgradeDefinition

## The round node the player clicks to buy the next level.
@export var buy_button: TextureButton
@export var icon_rect: TextureRect

@export var name_label: Label
@export var level_label: Label
@export var cost_label: Label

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

	icon_rect.texture = upgrade.icon
	name_label.text = upgrade.display_name
	_refresh()


## The round node's rect in this card's space, so connecting lines meet its edge.
func get_node_rect() -> Rect2:
	return buy_button.get_rect()


func _refresh() -> void:
	var level: int = _upgrade_manager.get_level(upgrade.key)

	level_label.text = "%d / %d" % [level, upgrade.get_max_level()]
	cost_label.text = _cost_text()
	buy_button.disabled = not _upgrade_manager.can_buy(upgrade.key)


func _cost_text() -> String:
	if _upgrade_manager.is_maxed(upgrade.key):
		return "Max"

	if not _upgrade_manager.is_unlocked(upgrade.key):
		return "Locked"

	return "%d soul" % _upgrade_manager.get_next_cost(upgrade.key)


func _on_buy_pressed() -> void:
	_upgrade_manager.buy(upgrade.key)
