## Keeps the save in a file with rolling backups.

class_name FileSaveStorage
extends SaveStorage

const TEMP_SUFFIX := ".tmp"
const INCOMING_SUFFIX := ".incoming"
const MAX_BACKUPS := 3

var _path: String
var _backup_gap_msec: int
var _next_backup_msec := 0


## Keeps a replaced save as a backup at most once every [param backup_gap_seconds].
func _init(path: String = "user://save_data.json", backup_gap_seconds: float = 10.0) -> void:
	_path = path
	_backup_gap_msec = roundi(backup_gap_seconds * 1000.0)


## Writes atomically with rolling backups, keeping the prior save and backups if the write fails.
func write(content: String) -> bool:
	var temp_path: String = _path + TEMP_SUFFIX
	var file := FileAccess.open(temp_path, FileAccess.WRITE)

	if file == null:
		return false

	file.store_string(content)
	file.flush()

	var write_error: Error = file.get_error()
	file.close()

	if write_error != OK and write_error != ERR_FILE_EOF:
		DirAccess.remove_absolute(temp_path)

		return false

	var incoming_path: String = _path + INCOMING_SUFFIX
	var primary_parked: bool = false

	if FileAccess.file_exists(_path):
		var park_error: int = DirAccess.rename_absolute(_path, incoming_path)

		if park_error != OK:
			DirAccess.remove_absolute(temp_path)

			return false

		primary_parked = true

	var commit_error: int = DirAccess.rename_absolute(temp_path, _path)

	if commit_error != OK:
		DirAccess.remove_absolute(temp_path)

		if primary_parked:
			DirAccess.rename_absolute(incoming_path, _path)

		return false

	if primary_parked:
		_back_up(incoming_path)

	return true


## Returns the primary save file's text, empty when it is missing or unreadable.
func read() -> String:
	return _read_path(_path)


## Older saves newest first, with empty ones omitted.
func read_fallbacks() -> Array[String]:
	# A game that closes mid-write can leave the last save here and none in its place.
	var paths: Array[String] = [_path + INCOMING_SUFFIX]

	for backup_index in range(1, MAX_BACKUPS + 1):
		paths.append(_backup_path(backup_index))

	var contents: Array[String] = []

	for path in paths:
		var content: String = _read_path(path)

		if content != "":
			contents.append(content)

	return contents


func _read_path(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)

	if file == null:
		return ""

	return file.get_as_text()


# Saves can come every second, so without a gap the backups would all be moments old.
func _back_up(replaced_path: String) -> void:
	var now_msec := Time.get_ticks_msec()

	if now_msec < _next_backup_msec:
		DirAccess.remove_absolute(replaced_path)

		return

	_next_backup_msec = now_msec + _backup_gap_msec

	_rotate_backups()
	DirAccess.rename_absolute(replaced_path, _backup_path(1))


func _rotate_backups() -> void:
	var oldest: String = _backup_path(MAX_BACKUPS)

	if FileAccess.file_exists(oldest):
		DirAccess.remove_absolute(oldest)

	for backup_index in range(MAX_BACKUPS - 1, 0, -1):
		var current_path: String = _backup_path(backup_index)

		if FileAccess.file_exists(current_path):
			DirAccess.rename_absolute(current_path, _backup_path(backup_index + 1))


func _backup_path(backup_index: int) -> String:
	var base: String = _path.get_basename()
	var extension: String = _path.get_extension()

	if extension == "":
		return "%s.%d" % [base, backup_index]

	return "%s.%d.%s" % [base, backup_index, extension]
