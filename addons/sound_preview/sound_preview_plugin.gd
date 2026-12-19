@tool
extends EditorPlugin

## On Space in the FileSystem dock, plays the selected sound and opens it in the Inspector, and a second press stops it.
## A dock floated into its own window is out of reach, since its keys go to that window.

var _player: AudioStreamPlayer


func _enter_tree() -> void:
	_player = AudioStreamPlayer.new()

	add_child(_player)


# Runs before the dock's own key handling, which would take Space first.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey

	if key == null or not key.pressed or key.echo or key.keycode != KEY_SPACE:
		return

	if not _file_list_has_focus():
		return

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


# Only the dock's file tree and file list, so a space typed into its filter or a rename still goes in.
func _file_list_has_focus() -> bool:
	var focus_owner := get_viewport().gui_get_focus_owner()

	if not (focus_owner is Tree or focus_owner is ItemList):
		return false

	return EditorInterface.get_file_system_dock().is_ancestor_of(focus_owner)


# The selection can start with the open folder, so the first sound in it is the one played.
func _selected_sound() -> AudioStream:
	var files := EditorInterface.get_resource_filesystem()

	for path in EditorInterface.get_selected_paths():
		if ClassDB.is_parent_class(files.get_file_type(path), "AudioStream"):
			return load(path) as AudioStream

	return null
