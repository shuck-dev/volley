class_name DevPanelContainer
extends PanelContainer

signal panel_popped_out(panel: Control)
signal panel_docked(panel: Control)

const DISPLAY_NAMES := {
	"DevItemUI": "Items",
	"DevShopPanel": "Shop",
	"DevBallStatePanel": "Ball State",
	"DevBouncePanel": "Bounce",
	"PlayerSprite": "Sprite",
	"DevArtPanel": "Art",
	"DevPlaytestPanel": "Playtest",
}

const TAB_MIN_WIDTH := 40

@export var tab_row: HBoxContainer
@export var content_area: VBoxContainer

var _drag := DraggableBehaviour.new()

var _panels: Array[Control] = []
var _active_panel: Control = null
var _tab_buttons: Array[Button] = []
var _pop_out_button: Button
var _toggle_button: Button
var _clear_save_button: Button
var _collapsed: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS

	_collect_panels()
	_build_tab_row()

	if _panels.size() > 0:
		_switch_tab(0)

	_toggle_button.button_pressed = true
	_on_toggle_pressed()


func _gui_input(event: InputEvent) -> void:
	if _drag.try_start(self, event):
		accept_event()


func _input(event: InputEvent) -> void:
	if _drag.update(self, event):
		get_viewport().set_input_as_handled()


## Returns the panel in the open tab, null when no tab is open.
func get_active_panel() -> Control:
	return _active_panel


## Returns the panel node named [param name_str], or null when none matches.
func get_panel_by_name(name_str: String) -> Control:
	for panel in _panels:
		if panel.name == name_str:
			return panel

	return null


## Opens the tab of the panel node named [param name_str], doing nothing when none matches.
func switch_tab_by_name(name_str: String) -> void:
	for index in _panels.size():
		if _panels[index].name == name_str:
			_switch_tab(index)

			return


func _collect_panels() -> void:
	for child in content_area.get_children():
		var panel := child as Control

		if panel != null:
			_panels.append(panel)
			panel.visible = false

			var panel_container := child as PanelContainer

			if panel_container != null:
				panel_container.add_theme_constant_override("content_margin_left", 0)
				panel_container.add_theme_constant_override("content_margin_right", 0)


func _build_tab_row() -> void:
	for child in tab_row.get_children():
		tab_row.remove_child(child)
		child.queue_free()

	_tab_buttons.clear()

	_toggle_button = Button.new()
	_toggle_button.text = "\u2630"
	_toggle_button.focus_mode = Control.FOCUS_NONE
	_toggle_button.tooltip_text = "Collapse / expand"
	_toggle_button.custom_minimum_size = Vector2(24, 24)
	_toggle_button.toggle_mode = true
	_toggle_button.pressed.connect(_on_toggle_pressed)

	tab_row.add_child(_toggle_button)

	for index in _panels.size():
		var btn := Button.new()
		btn.text = DISPLAY_NAMES.get(_panels[index].name, str(_panels[index].name))
		btn.focus_mode = Control.FOCUS_NONE
		btn.toggle_mode = true
		btn.custom_minimum_size.x = TAB_MIN_WIDTH
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(_on_tab_pressed.bind(index))

		tab_row.add_child(btn)

		_tab_buttons.append(btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	tab_row.add_child(spacer)

	_pop_out_button = Button.new()
	_pop_out_button.text = "\u2197"
	_pop_out_button.focus_mode = Control.FOCUS_NONE
	_pop_out_button.tooltip_text = "Pop out active panel"
	_pop_out_button.custom_minimum_size = Vector2(24, 24)
	_pop_out_button.pressed.connect(_on_pop_out_pressed)

	tab_row.add_child(_pop_out_button)

	_clear_save_button = Button.new()
	_clear_save_button.text = "Clear Save"
	_clear_save_button.focus_mode = Control.FOCUS_NONE
	_clear_save_button.custom_minimum_size = Vector2(40, 24)
	_clear_save_button.pressed.connect(_on_clear_save_pressed)

	tab_row.add_child(_clear_save_button)


func _on_tab_pressed(index: int) -> void:
	_switch_tab(index)


func _rebuild_tabs() -> void:
	_build_tab_row()

	if _panels.size() > 0:
		_switch_tab(0)
	else:
		_active_panel = null

		if not _collapsed:
			content_area.visible = false
			offset_bottom = offset_top + tab_row.size.y + 4


func _switch_tab(index: int) -> void:
	if index < 0 or index >= _panels.size():
		return

	for button_index in _tab_buttons.size():
		_tab_buttons[button_index].button_pressed = (button_index == index)

	_active_panel = _panels[index]

	for panel in _panels:
		if is_instance_valid(panel) and panel.get_parent() == content_area:
			panel.visible = (panel == _active_panel)

	if not _collapsed:
		content_area.visible = true
		_fit_to_content()


func _on_pop_out_pressed() -> void:
	if _active_panel == null:
		return

	if _active_panel.get_parent() != content_area:
		return

	var dev_hud := get_parent()

	if dev_hud == null:
		return

	var panel: Control = _active_panel
	_panels.erase(panel)
	_rebuild_tabs()
	_detach_panel(panel, dev_hud)

	panel_popped_out.emit(panel)


func _detach_panel(panel: Control, dev_hud: Node) -> void:
	content_area.remove_child(panel)

	var pop_scene := load("res://scenes/dev/pop_wrapper.tscn") as PackedScene
	var wrapper: PopWrapper = pop_scene.instantiate()

	wrapper.pop_label.text = DISPLAY_NAMES.get(panel.name, str(panel.name))
	wrapper.dock_button.pressed.connect(_on_dock_pressed.bind(panel, wrapper))

	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	wrapper.inner_box.add_child(panel)

	dev_hud.add_child(wrapper)

	wrapper.position = Vector2(position.x + size.x + 20, position.y)
	panel.visible = true
	wrapper.visible = true


func _on_dock_pressed(panel: Control, wrapper: PopWrapper) -> void:
	wrapper.inner_box.remove_child(panel)

	var dev_hud := wrapper.get_parent()

	if dev_hud == null:
		return

	wrapper.remove_child(wrapper.inner_box)
	dev_hud.remove_child(wrapper)
	wrapper.queue_free()

	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_panels.append(panel)

	content_area.add_child(panel)

	panel.visible = false
	panel.position = Vector2.ZERO
	panel.anchors_preset = Control.PRESET_TOP_LEFT

	_rebuild_tabs()

	if _panels.has(panel):
		_switch_tab(_panels.find(panel))

	panel_docked.emit(panel)


func _on_toggle_pressed() -> void:
	_collapsed = _toggle_button.button_pressed

	if _collapsed:
		_collapse_container()
	else:
		_expand_container()


func _collapse_container() -> void:
	for index in tab_row.get_child_count():
		var tab: Control = tab_row.get_child(index)
		tab.visible = (index == 0)

	content_area.visible = false
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	offset_bottom = offset_top + _toggle_button.size.y + 4


func _expand_container() -> void:
	for child: Control in tab_row.get_children():
		child.visible = true

	content_area.visible = true
	remove_theme_stylebox_override("panel")
	_fit_to_content()


func _fit_to_content() -> void:
	if _active_panel != null and _active_panel.get_parent() == content_area:
		offset_bottom = offset_top + tab_row.size.y + _active_panel.size.y + 8


func _on_clear_save_pressed() -> void:
	SaveManager.clear_save()
	get_tree().reload_current_scene()
	SaveManager.unblock_writes.call_deferred()
