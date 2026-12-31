## Keeps the save in a file, with backups that reach further back the older they are.

class_name FileSaveStorage
extends SaveStorage

const NEW_SUFFIX := ".tmp"
const MAX_BACKUPS := 5

## How many times longer each backup is kept than the one before it.
const BACKUP_GAP_GROWTH := 10.0

var _path: String
var _first_backup_gap: float


## Keeps the newest backup for [param first_backup_gap] seconds before replacing it.
func _init(path: String = "user://save_data.json", first_backup_gap: float = 10.0) -> void:
	_path = path
	_first_backup_gap = first_backup_gap


## Replaces the save, keeping the old one when the new one cannot be written whole.
func write(content: String) -> bool:
	var new_path: String = _path + NEW_SUFFIX

	if not _store(new_path, content):
		DirAccess.remove_absolute(new_path)

		return false

	if FileAccess.file_exists(_path) and _make_room_for_backup(1):
		DirAccess.copy_absolute(_path, _backup_path(1))

	return DirAccess.rename_absolute(new_path, _path) == OK


## Returns the save file's text, empty when it is missing or unreadable.
func read() -> String:
	return _read_path(_path)


## Other copies of the save newest first, with empty ones omitted.
func read_fallbacks() -> Array[String]:
	# Windows removes the old save before the new one takes its name, so a crash can leave only this.
	var paths: Array[String] = [_path + NEW_SUFFIX]

	for backup_index in range(1, MAX_BACKUPS + 1):
		paths.append(_backup_path(backup_index))

	var contents: Array[String] = []

	for path in paths:
		var content: String = _read_path(path)

		if content != "":
			contents.append(content)

	return contents


## Seconds the backup at [param backup_index] is kept, counting from 1.
static func backup_gap(backup_index: int, first_gap: float) -> float:
	return first_gap * pow(BACKUP_GAP_GROWTH, backup_index - 1)


# Reads the file back, since Godot can report a write to a full disk as a success.
func _store(path: String, content: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)

	if file == null:
		return false

	file.store_string(content)
	file.close()

	return _read_path(path) == content


func _read_path(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)

	if file == null:
		return ""

	return file.get_as_text()


# A backup moves on only once its own gap is up, so a run of saves cannot push the old ones out.
func _make_room_for_backup(backup_index: int) -> bool:
	var path: String = _backup_path(backup_index)

	if not FileAccess.file_exists(path):
		return true

	if _seconds_since_written(path) < backup_gap(backup_index, _first_backup_gap):
		return false

	if backup_index < MAX_BACKUPS and _make_room_for_backup(backup_index + 1):
		DirAccess.rename_absolute(path, _backup_path(backup_index + 1))

	return true


# Counts either way, so a clock moved back does not stop backups until it catches up.
func _seconds_since_written(path: String) -> float:
	return absf(Time.get_unix_time_from_system() - FileAccess.get_modified_time(path))


func _backup_path(backup_index: int) -> String:
	var base: String = _path.get_basename()
	var extension: String = _path.get_extension()

	if extension == "":
		return "%s.%d" % [base, backup_index]

	return "%s.%d.%s" % [base, backup_index, extension]
