@tool
extends EditorPlugin

## Plays the sound selected in the FileSystem dock when Space is pressed there, and stops it on a second press.

var _player: AudioStreamPlayer


func _enter_tree() -> void:
	_player = AudioStreamPlayer.new()
	add_child(_player)


func _exit_tree() -> void:
	_player.queue_free()


# Runs before the dock's own key handling, which would take Space first.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey

	if key == null or not key.pressed or key.echo or key.keycode != KEY_SPACE:
		return

	if not _file_system_dock_has_focus():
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


func _file_system_dock_has_focus() -> bool:
	var focus_owner := get_viewport().gui_get_focus_owner()

	if focus_owner == null:
		return false

	return EditorInterface.get_file_system_dock().is_ancestor_of(focus_owner)


func _selected_sound() -> AudioStream:
	var paths := EditorInterface.get_selected_paths()

	if paths.is_empty() or not ResourceLoader.exists(paths[0], "AudioStream"):
		return null

	return load(paths[0]) as AudioStream
