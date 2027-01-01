## A playtest CSV, each row stamped with wall time and with game time that leaves out pauses.

class_name PlaytestLog
extends RefCounted

const DIRECTORY := "user://playtest"

## Absolute path of the open or most recent file, empty before the first.
var path := ""

var _file: FileAccess
var _wall_start_milliseconds := 0
var _game_seconds := 0.0


## Opens a new file named for the local date and time, returning whether it opened.
func open(state_columns: PackedStringArray) -> bool:
	DirAccess.make_dir_recursive_absolute(DIRECTORY)

	_file = FileAccess.open(_unique_path(), FileAccess.WRITE)

	if _file == null:
		return false

	path = _file.get_path_absolute()
	_file.store_line("wall_seconds,game_seconds,event,%s,detail" % ",".join(state_columns))

	_wall_start_milliseconds = Time.get_ticks_msec()
	_game_seconds = 0.0

	return true


## Closes the file, doing nothing when none is open.
func close() -> void:
	if _file == null:
		return

	_file.close()
	_file = null


## True from opening a file until it is closed.
func is_open() -> bool:
	return _file != null


## Adds [param delta] seconds of unpaused play to the game-time column.
func advance(delta: float) -> void:
	_game_seconds += delta


## Writes one row, with [param state] in the same order as the columns given to [method open].
func write(event: String, state: Array[int], detail: String) -> void:
	var wall_seconds := (Time.get_ticks_msec() - _wall_start_milliseconds) / 1000.0
	var state_columns := ",".join(state.map(func(value: int) -> String: return str(value)))
	var quoted_detail := detail.replace('"', '""')

	_file.store_line(
		'%.3f,%.3f,%s,%s,"%s"' % [wall_seconds, _game_seconds, event, state_columns, quoted_detail]
	)

	_file.flush()


func _unique_path() -> String:
	var stamp := Time.get_datetime_string_from_system(false).replace("T", "_").replace(":", "-")
	var candidate := "%s/%s.csv" % [DIRECTORY, stamp]
	var suffix := 2

	while FileAccess.file_exists(candidate):
		candidate = "%s/%s_%d.csv" % [DIRECTORY, stamp, suffix]
		suffix += 1

	return candidate
