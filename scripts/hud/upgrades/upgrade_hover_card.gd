## The upgrade detail card that follows the hovered node.

class_name UpgradeHoverCard
extends PanelContainer

## How far a screen size may sit above a whole number of pixels and still count as it.
const SCALE_TOLERANCE := 0.01

## The smallest screen scale the card uses, keeping a collapsed transform above zero.
const MIN_SCREEN_SCALE := 0.01

@export var name_label: Label
@export var description_label: Label
@export var divider: Control
@export var level_label: Label

@export_group("Cost")
@export var cost_row: Control
@export var cost_label: Label

## The cost colour for a level the player cannot afford.
@export var short_cost_colour := Color(1.0, 0.663, 0.561)

@export_group("Placement")
## Space between the node and the card, in pixels.
@export var card_gap := 14.0

var _upgrade: UpgradeDefinition
var _node_rect: Rect2
var _window_size: Vector2


func _ready() -> void:
	get_viewport().size_changed.connect(_on_screen_scale_changed)
	UpgradeManager.upgrade_level_changed.connect(_refill.unbind(2))
	EconomyManager.soul_balance_changed.connect(_refill.unbind(1))
	hide()


## Shows the card beside [param node_rect], on the right unless that would leave the window.
func show_for(upgrade: UpgradeDefinition, node_rect: Rect2, window_size: Vector2) -> void:
	_upgrade = upgrade
	_node_rect = node_rect
	_window_size = window_size
	_fill(upgrade)
	show()
	_place_after_layout()


func _refill() -> void:
	if _is_showing():
		_fill(_upgrade)
		_place_after_layout()


func _is_showing() -> bool:
	return visible and _upgrade != null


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

	if upgrade.is_continuation():
		return "Requires %s at max level" % required.display_name

	return "Requires %s" % required.display_name


func _level_text(upgrade: UpgradeDefinition) -> String:
	if UpgradeManager.is_maxed(upgrade.key):
		return "Maxed"

	return "Level %d of %d" % [UpgradeManager.get_level(upgrade.key), upgrade.get_max_level()]


func _fill_cost(upgrade: UpgradeDefinition) -> void:
	var cost := UpgradeManager.get_next_cost(upgrade.key)

	cost_label.text = str(cost)

	if cost > EconomyManager.get_soul_balance():
		cost_label.add_theme_color_override("font_color", short_cost_colour)
	else:
		cost_label.remove_theme_color_override("font_color")


func _place_after_layout() -> void:
	modulate.a = 0.0
	_place()

	if not get_tree().process_frame.is_connected(_settle):
		# An autowrap label has no width at first measure, so place again after layout, godot#47005.
		get_tree().process_frame.connect(_settle, CONNECT_ONE_SHOT)


func _settle() -> void:
	if visible:
		_place()
		modulate.a = 1.0


func _place() -> void:
	reset_size()
	_snap_size_to_screen_pixels()

	var right_x := _node_rect.end.x + card_gap
	var left_x := _node_rect.position.x - card_gap - size.x
	var top := _node_rect.get_center().y - size.y / 2.0

	position.x = right_x if right_x + size.x <= _window_size.x else left_x
	position.y = clampf(top, 0.0, maxf(_window_size.y - size.y, 0.0))
	_snap_position_to_screen_pixels()


func _on_screen_scale_changed() -> void:
	if _is_showing():
		_window_size = get_parent_area_size()
		_place_after_layout()


func _snap_size_to_screen_pixels() -> void:
	var screen_scale := _screen_scale()

	var screen_size := size * screen_scale - Vector2.ONE * SCALE_TOLERANCE

	size = screen_size.ceil() / screen_scale


func _snap_position_to_screen_pixels() -> void:
	var to_screen := _to_screen()
	var screen_remainder := to_screen.origin.round() - to_screen.origin

	position += to_screen.affine_inverse().basis_xform(screen_remainder)


func _screen_scale() -> float:
	return maxf(_to_screen().get_scale().x, MIN_SCREEN_SCALE)


func _to_screen() -> Transform2D:
	return get_viewport().get_final_transform() * get_global_transform_with_canvas()
