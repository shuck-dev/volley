class_name UpgradeHoverCard
extends PanelContainer

@export var name_label: Label
@export var description_label: Label
@export var level_label: Label
@export var cost_row: Control
@export var cost_label: Label

## Space between the node and the card.
@export var gap := 14.0

## Cost colour when the player has too little soul for the next level.
@export var short_cost_color := Color(0.718, 0.373, 0.282)

var _upgrade: UpgradeDefinition


func _ready() -> void:
	UpgradeManager.upgrade_level_changed.connect(_refill.unbind(2))
	BallManager.soul_balance_changed.connect(_refill.unbind(1))
	hide()


## Shows the card beside node_rect, on the right unless that would leave the window.
func show_for(upgrade: UpgradeDefinition, node_rect: Rect2, window_size: Vector2) -> void:
	_upgrade = upgrade
	_fill(upgrade)
	show()
	reset_size()

	var right_x := node_rect.end.x + gap
	var left_x := node_rect.position.x - gap - size.x
	var top := node_rect.get_center().y - size.y / 2.0

	position.x = right_x if right_x + size.x <= window_size.x else left_x
	position.y = clampf(top, 0.0, maxf(window_size.y - size.y, 0.0))


func _refill() -> void:
	if visible and _upgrade != null:
		_fill(_upgrade)


func _fill(upgrade: UpgradeDefinition) -> void:
	var level := UpgradeManager.get_level(upgrade.key)
	var max_level := upgrade.get_max_level()
	var buyable := (
		UpgradeManager.is_unlocked(upgrade.key) and not UpgradeManager.is_maxed(upgrade.key)
	)

	name_label.text = upgrade.display_name if upgrade.display_name else "Undiscovered"
	description_label.text = (
		upgrade.description if upgrade.description else "Something grows here later."
	)
	level_label.text = _level_text(upgrade, level, max_level)
	cost_row.visible = buyable

	if buyable:
		_fill_cost(upgrade)


func _level_text(upgrade: UpgradeDefinition, level: int, max_level: int) -> String:
	if upgrade.placeholder:
		return "Not yet available"

	if not UpgradeManager.is_unlocked(upgrade.key):
		var required := UpgradeManager.definitions[upgrade.required_upgrade]

		return "Requires %s" % required.display_name

	if level >= max_level:
		return "Maxed"

	return "Level %d of %d" % [level + 1, max_level]


func _fill_cost(upgrade: UpgradeDefinition) -> void:
	var cost := UpgradeManager.get_next_cost(upgrade.key)
	var shortfall := cost - BallManager.get_soul_balance()

	if shortfall > 0:
		cost_label.text = "%d · %d more" % [cost, shortfall]
		cost_label.add_theme_color_override("font_color", short_cost_color)
	else:
		cost_label.text = str(cost)
		cost_label.remove_theme_color_override("font_color")
