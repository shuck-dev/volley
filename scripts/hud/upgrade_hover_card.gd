class_name UpgradeHoverCard
extends PanelContainer

@export var name_label: Label
@export var description_label: Label
@export var level_label: Label
@export var cost_row: Control
@export var cost_label: Label

## Space between the node and the card.
@export var gap := 14.0

var _upgrade_manager: UpgradeManager


func _ready() -> void:
	if _upgrade_manager == null:
		_upgrade_manager = UpgradeManager

	hide()


## Shows the card beside node_rect, on the right unless that would leave the window.
func show_for(upgrade: UpgradeDefinition, node_rect: Rect2, window_size: Vector2) -> void:
	_fill(upgrade)
	show()
	reset_size()

	var right_x := node_rect.end.x + gap
	var left_x := node_rect.position.x - gap - size.x
	var top := node_rect.get_center().y - size.y / 2.0

	position.x = right_x if right_x + size.x <= window_size.x else left_x
	position.y = clampf(top, 0.0, maxf(window_size.y - size.y, 0.0))


func _fill(upgrade: UpgradeDefinition) -> void:
	var level := _upgrade_manager.get_level(upgrade.key)
	var max_level := upgrade.get_max_level()
	var buyable := not upgrade.placeholder and level < max_level

	name_label.text = upgrade.display_name if upgrade.display_name else "Undiscovered"
	description_label.text = (
		upgrade.description if upgrade.description else "Something grows here later."
	)
	cost_row.visible = buyable

	if upgrade.placeholder:
		level_label.text = "Not yet available"
	elif level >= max_level:
		level_label.text = "Maxed"
	else:
		level_label.text = "Level %d of %d" % [level + 1, max_level]

	if buyable:
		cost_label.text = str(_upgrade_manager.get_next_cost(upgrade.key))
