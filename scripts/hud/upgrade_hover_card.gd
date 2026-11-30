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
@export var short_cost_color := Color(1.0, 0.663, 0.561)

var _upgrade: UpgradeDefinition
var _node_rect: Rect2
var _window_size: Vector2


func _ready() -> void:
	UpgradeManager.upgrade_level_changed.connect(_refill.unbind(2))
	BallManager.soul_balance_changed.connect(_refill.unbind(1))
	ProgressionManager.partner_recruited.connect(_refill.unbind(1))
	hide()


## Shows the card beside node_rect, on the right unless that would leave the window.
func show_for(upgrade: UpgradeDefinition, node_rect: Rect2, window_size: Vector2) -> void:
	_upgrade = upgrade
	_node_rect = node_rect
	_window_size = window_size
	_fill(upgrade)
	show()
	_place_after_layout()


func _refill() -> void:
	if visible and _upgrade != null:
		_fill(_upgrade)
		_place_after_layout()


## A wrapping label's height follows its width, which only settles on the next layout pass,
## so the card is sized again a frame later and stays hidden until then.
func _place_after_layout() -> void:
	modulate.a = 0.0
	_place()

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


func _fill(upgrade: UpgradeDefinition) -> void:
	var buyable := (
		UpgradeManager.is_unlocked(upgrade.key) and not UpgradeManager.is_maxed(upgrade.key)
	)

	name_label.text = _name_of(upgrade)
	description_label.text = (
		upgrade.description if upgrade.description else "Something grows here later."
	)
	level_label.text = _level_text(upgrade)
	cost_row.visible = buyable

	if buyable:
		_fill_cost(upgrade)


func _name_of(upgrade: UpgradeDefinition) -> String:
	return upgrade.display_name if upgrade.display_name else "Undiscovered"


func _level_text(upgrade: UpgradeDefinition) -> String:
	if upgrade.placeholder:
		return "Not yet available"

	if not UpgradeManager.is_unlocked(upgrade.key):
		return _requirement_text(upgrade)

	if UpgradeManager.is_maxed(upgrade.key):
		return "Maxed"

	return "Level %d of %d" % [UpgradeManager.get_level(upgrade.key) + 1, upgrade.get_max_level()]


func _requirement_text(upgrade: UpgradeDefinition) -> String:
	var required := upgrade.required_upgrade

	if required != &"" and UpgradeManager.get_level(required) == 0:
		return "Requires %s" % _name_of(UpgradeManager.definitions[required])

	return "Requires a partner"


func _fill_cost(upgrade: UpgradeDefinition) -> void:
	var cost := UpgradeManager.get_next_cost(upgrade.key)

	cost_label.text = str(cost)

	if cost > BallManager.get_soul_balance():
		cost_label.add_theme_color_override("font_color", short_cost_color)
	else:
		cost_label.remove_theme_color_override("font_color")
