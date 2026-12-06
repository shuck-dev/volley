## The upgrade detail card that follows the hovered node.

class_name UpgradeHoverCard
extends PanelContainer

@export var name_label: Label
@export var description_label: Label
@export var divider: Control
@export var level_label: Label
@export var cost_row: Control
@export var cost_label: Label

## Space between the node and the card.
@export var gap := 14.0

## Cost colour when the player has too little soul for the next level.
@export var short_cost_color := Color(1.0, 0.663, 0.561)

var _upgrade: UpgradeDefinition
var _node_rect: Rect2
var _window_size: Vector2


func _ready() -> void:
	UpgradeManager.upgrade_level_changed.connect(_refill.unbind(2))
	EconomyManager.soul_balance_changed.connect(_refill.unbind(1))
	hide()


## Shows the card beside node_rect, on the right unless that would leave the window.
func show_for(upgrade: UpgradeDefinition, node_rect: Rect2, window_size: Vector2) -> void:
	_upgrade = upgrade
	_node_rect = node_rect
	_window_size = window_size
	_fill(upgrade)
	show()

	# An autowrap label measures its height before it has a width, so the card is placed again after layout, godot#47005.
	@warning_ignore("missing_await")
	_place_after_layout()


func _refill() -> void:
	if visible and _upgrade != null:
		_fill(_upgrade)

		# An autowrap label measures its height before it has a width, so the card is placed again after layout, godot#47005.
		@warning_ignore("missing_await")
		_place_after_layout()


func _fill(upgrade: UpgradeDefinition) -> void:
	var unlocked := UpgradeManager.is_unlocked(upgrade.key)
	var buyable := unlocked and not UpgradeManager.is_maxed(upgrade.key)
	var description := upgrade.format_description()

	name_label.visible = unlocked
	description_label.visible = unlocked and not description.is_empty()
	divider.visible = description_label.visible
	cost_row.visible = buyable

	if not unlocked:
		level_label.text = _locked_text(upgrade)

		return

	name_label.text = upgrade.display_name
	description_label.text = description
	level_label.text = _level_text(upgrade)

	if buyable:
		_fill_cost(upgrade)


func _locked_text(upgrade: UpgradeDefinition) -> String:
	var required := UpgradeManager.definitions[upgrade.required_upgrade]

	return "Requires %s" % required.display_name


func _level_text(upgrade: UpgradeDefinition) -> String:
	if UpgradeManager.is_maxed(upgrade.key):
		return "Maxed"

	return "Level %d of %d" % [UpgradeManager.get_level(upgrade.key), upgrade.get_max_level()]


func _fill_cost(upgrade: UpgradeDefinition) -> void:
	var cost := UpgradeManager.get_next_cost(upgrade.key)

	cost_label.text = str(cost)

	if cost > EconomyManager.get_soul_balance():
		cost_label.add_theme_color_override("font_color", short_cost_color)
	else:
		cost_label.remove_theme_color_override("font_color")


func _place_after_layout() -> void:
	modulate.a = 0.0
	_place()

	# An autowrap label measures its height before it has a width, so wait a frame for layout, godot#83546.
	await get_tree().process_frame

	if not visible:
		return

	_place()
	modulate.a = 1.0


func _place() -> void:
	reset_size()

	var right_x := _node_rect.end.x + gap
	var left_x := _node_rect.position.x - gap - size.x
	var top := _node_rect.get_center().y - size.y / 2.0

	position.x = right_x if right_x + size.x <= _window_size.x else left_x
	position.y = clampf(top, 0.0, maxf(_window_size.y - size.y, 0.0))
