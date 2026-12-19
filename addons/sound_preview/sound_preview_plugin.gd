@tool
extends EditorPlugin

## In the FileSystem dock, Space plays and inspects the selected sound, and Up and Down select in the file list.
## A dock floated into its own window is out of reach.

var _player: AudioStreamPlayer


func _enter_tree() -> void:
	_player = AudioStreamPlayer.new()

	add_child(_player)


# Runs before the dock's own key handling, which would take these keys first.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey

	if key == null or not key.pressed or key.is_command_or_control_pressed() or key.shift_pressed or key.alt_pressed:
		return

	var focus_owner := _dock_list_with_focus()

	if focus_owner == null:
		return

	if key.keycode == KEY_SPACE and not key.echo:
		_toggle_selected_sound()
	elif focus_owner is ItemList and key.keycode in [KEY_UP, KEY_DOWN]:
		_select_neighbour(focus_owner, -1 if key.keycode == KEY_UP else 1)


func _toggle_selected_sound() -> void:
	var stream := _selected_sound()

	if stream == null:
		return

	get_viewport().set_input_as_handled()

	if _player.playing and _player.stream == stream:
		_player.stop()

		return

	_player.stream = stream
	_player.play()

	EditorInterface.edit_resource(stream)


# The file list only moves its cursor on an arrow, so the selection, which Space reads, moves with it here.
func _select_neighbour(files: ItemList, step: int) -> void:
	if files.get_max_columns() != 1:
		return

	var selected := files.get_selected_items()
	var to: int = selected[0] if not selected.is_empty() else -step

	get_viewport().set_input_as_handled()

	# Steps over the folder's "..", which cannot be selected.
	while true:
		to += step

		if to < 0 or to >= files.item_count:
			return

		if files.is_item_selectable(to):
			break

	files.select(to)
	files.ensure_current_is_visible()

	files.multi_selected.emit(to, true)


# Only the dock's file tree and file list, so a space typed into its filter or a rename still goes in.
func _dock_list_with_focus() -> Control:
	var focus_owner := get_viewport().gui_get_focus_owner()

	if not (focus_owner is Tree or focus_owner is ItemList):
		return null

	if not EditorInterface.get_file_system_dock().is_ancestor_of(focus_owner):
		return null

	return focus_owner


# The selection can start with the open folder, so the first sound in it is the one played.
func _selected_sound() -> AudioStream:
	var files := EditorInterface.get_resource_filesystem()

	for path in EditorInterface.get_selected_paths():
		if ClassDB.is_parent_class(files.get_file_type(path), "AudioStream"):
			return load(path) as AudioStream

	return null
