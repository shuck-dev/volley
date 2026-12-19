@tool
extends EditorPlugin

## In the FileSystem dock, Space plays and inspects the selected sound, and Up and Down select and inspect the next item.
## A dock floated into its own window is out of reach.

## The dock's tree holds each path in its only column.
const _PATH_COLUMN := 0

var _player := AudioStreamPlayer.new()


func _enter_tree() -> void:
	add_child(_player)


# Runs before the dock's own key handling, which would take these keys first.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey

	if key == null or not _is_plain_press(key):
		return

	var dock_list := _dock_list_with_focus()

	if dock_list == null:
		return

	if key.keycode == KEY_SPACE and not key.echo:
		_play_or_stop_selected_sound()
	elif key.keycode == KEY_UP or key.keycode == KEY_DOWN:
		_select_with_arrow(dock_list, -1 if key.keycode == KEY_UP else 1)


func _is_plain_press(key: InputEventKey) -> bool:
	return key.pressed and not (key.is_command_or_control_pressed() or key.shift_pressed or key.alt_pressed)


func _play_or_stop_selected_sound() -> void:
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


# Either dock list moves only its cursor on an arrow, so the selection, which Space reads, moves with it here.
func _select_with_arrow(dock_list: Control, step: int) -> void:
	if dock_list is Tree:
		# Waits for the tree to move its cursor first.
		_select_tree_cursor.call_deferred(dock_list)
	elif dock_list is ItemList and _is_single_column(dock_list):
		_step_selection(dock_list, step)


func _select_tree_cursor(file_tree: Tree) -> void:
	var cursor := file_tree.get_selected()

	if cursor == null or cursor.is_selected(_PATH_COLUMN):
		return

	file_tree.deselect_all()
	cursor.select(_PATH_COLUMN)

	# The dock reads the new path from this signal, as it does after a click.
	file_tree.multi_selected.emit(cursor, _PATH_COLUMN, true)

	_inspect_selected_sound()


# The thumbnail grid keeps its own arrows, since Up and Down there move by a row.
func _is_single_column(file_list: ItemList) -> bool:
	return file_list.get_max_columns() == 1


func _step_selection(file_list: ItemList, step: int) -> void:
	get_viewport().set_input_as_handled()

	var selected := file_list.get_selected_items()
	var from_index: int = selected[0] if not selected.is_empty() else -1
	var next_index := _next_selectable_index(file_list, from_index, step)

	if next_index == -1:
		return

	file_list.select(next_index)
	file_list.ensure_current_is_visible()

	file_list.multi_selected.emit(next_index, true)

	_inspect_selected_sound()


# Arrowing past scenes and models would load each one, so only a sound opens.
func _inspect_selected_sound() -> void:
	var stream := _selected_sound()

	if stream != null:
		EditorInterface.edit_resource(stream)


# With no selection, either arrow starts from the top.
# A folder's "..", which cannot be selected, is passed over.
func _next_selectable_index(file_list: ItemList, from_index: int, step: int) -> int:
	var direction := step if from_index != -1 else 1
	var candidate_index := from_index + step if from_index != -1 else 0

	while candidate_index >= 0 and candidate_index < file_list.item_count:
		if file_list.is_item_selectable(candidate_index):
			return candidate_index

		candidate_index += direction

	return -1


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
