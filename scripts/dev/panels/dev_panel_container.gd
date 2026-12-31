## The debug menu, a bar of tabs over the panel of the open one.

class_name DevPanelContainer
extends PanelContainer

const TITLES: Dictionary[StringName, String] = {
	&"OverlaysPanel": "Overlays",
	&"LiveBallsPanel": "Live Balls",
	&"SoulShopPanel": "Soul & Shop",
	&"CharacterArtPanel": "Character Art",
	&"RecordingPanel": "Recording",
}

const HINTS: Dictionary[StringName, String] = {
	&"OverlaysPanel": "Draw hitboxes, paths and guides over the game",
	&"LiveBallsPanel": "See what each ball is doing right now",
	&"SoulShopPanel": "Change your soul and check the shop's prices",
	&"CharacterArtPanel": "Compare and resize the characters' sprites",
	&"RecordingPanel": "Record a playtest to a file",
}

const CLEAR_SAVE_TEXT := "Clear Save"
const CONFIRM_CLEAR_TEXT := "Click to wipe"
const CLEAR_SAVE_WIDTH := 110.0

## The gap between the menu and a panel popped out of it, in pixels.
const POP_OUT_GAP := 20.0

## How long a first press on Clear Save waits for the second, in seconds.
@export var confirm_seconds := 3.0

## The bar along the top.
@export var tab_row: HBoxContainer

## Holds every panel, the open tab's alone showing.
@export var content_area: VBoxContainer

var _drag := DraggableBehaviour.new()

var _tab_order: Array[Control] = []
var _panels: Array[Control] = []
var _active_panel: Control = null
var _tab_buttons: Array[Button] = []
var _toggle_button: Button
var _clear_save_button: Button
var _is_collapsed := true
var _is_clear_confirmed := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS

	_tab_order.assign(content_area.get_children())
	_panels = _tab_order.duplicate()

	_build_tab_row()
	_open_tab(0)
	_apply_collapsed()

	content_area.minimum_size_changed.connect(_fit_to_content)


func _gui_input(event: InputEvent) -> void:
	if _drag.try_start(self, event):
		accept_event()


func _input(event: InputEvent) -> void:
	if _drag.update(self, event):
		get_viewport().set_input_as_handled()


func _build_tab_row() -> void:
	for child: Node in tab_row.get_children():
		tab_row.remove_child(child)
		child.queue_free()

	_toggle_button = _add_button("", "Open or close the debug menu", _on_toggle_pressed)
	_toggle_button.theme_type_variation = &"DebugMenuButton"

	_add_tab_buttons()
	_add_spacer()

	var pop_out_button: Button = _add_button(
		"", "Move this tab into a window of its own", _on_pop_out_pressed
	)

	pop_out_button.theme_type_variation = &"DebugPopOutButton"

	tab_row.add_child(VSeparator.new())

	_clear_save_button = _add_button("", "Wipe the save and start again", _on_clear_save_pressed)
	_clear_save_button.custom_minimum_size.x = CLEAR_SAVE_WIDTH

	_stop_asking()


func _add_tab_buttons() -> void:
	_tab_buttons.clear()

	for index: int in _panels.size():
		var panel_name: StringName = _panels[index].name

		var tab_button: Button = _add_button(
			TITLES[panel_name], HINTS[panel_name], _open_tab.bind(index)
		)

		tab_button.toggle_mode = true

		_tab_buttons.append(tab_button)


func _add_button(text: String, hint: String, handler: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = hint
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(handler)

	tab_row.add_child(button)

	return button


func _add_spacer() -> void:
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	tab_row.add_child(spacer)


func _open_tab(index: int) -> void:
	_active_panel = _panels[index] if index < _panels.size() else null

	for button_index: int in _tab_buttons.size():
		_tab_buttons[button_index].set_pressed_no_signal(button_index == index)

	for panel: Control in _panels:
		panel.visible = panel == _active_panel

	_fit_to_content()


func _apply_collapsed() -> void:
	for tab: Control in tab_row.get_children():
		tab.visible = tab == _toggle_button or not _is_collapsed

	content_area.visible = not _is_collapsed
	theme_type_variation = &"DebugMenuClosed" if _is_collapsed else &"DebugMenu"

	_fit_to_content()


# Deferred, as the minimum size settles only once the containers inside have been sorted.
func _fit_to_content() -> void:
	reset_size.call_deferred()


func _on_toggle_pressed() -> void:
	_is_collapsed = not _is_collapsed

	_apply_collapsed()


func _on_pop_out_pressed() -> void:
	if _active_panel == null:
		return

	var panel: Control = _active_panel

	_panels.erase(panel)
	content_area.remove_child(panel)

	_build_tab_row()
	_open_tab(0)
	_pop_out(panel)


func _pop_out(panel: Control) -> void:
	var pop_scene: PackedScene = load("res://scenes/dev/pop_wrapper.tscn")
	var wrapper: PopWrapper = pop_scene.instantiate()
	wrapper.pop_label.text = TITLES[panel.name]
	wrapper.dock_button.pressed.connect(_on_dock_pressed.bind(panel, wrapper))

	wrapper.inner_box.add_child(panel)

	add_sibling(wrapper)

	wrapper.position = position + Vector2(size.x + POP_OUT_GAP, 0.0)
	panel.visible = true


func _on_dock_pressed(panel: Control, wrapper: PopWrapper) -> void:
	wrapper.inner_box.remove_child(panel)
	wrapper.queue_free()

	content_area.add_child(panel)

	_panels = _tab_order.filter(func(tab: Control) -> bool: return tab.get_parent() == content_area)

	_build_tab_row()
	_open_tab(_panels.find(panel))


func _on_clear_save_pressed() -> void:
	if not _is_clear_confirmed:
		_ask_to_confirm_clear()

		return

	_stop_asking()

	SaveManager.clear_save()
	get_tree().reload_current_scene()
	SaveManager.unblock_writes.call_deferred()


func _ask_to_confirm_clear() -> void:
	_is_clear_confirmed = true
	_clear_save_button.text = CONFIRM_CLEAR_TEXT
	_clear_save_button.theme_type_variation = &"DebugDangerButton"

	get_tree().create_timer(confirm_seconds).timeout.connect(_stop_asking)


func _stop_asking() -> void:
	_is_clear_confirmed = false
	_clear_save_button.text = CLEAR_SAVE_TEXT
	_clear_save_button.theme_type_variation = &""
