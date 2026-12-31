extends Node

## Saves and loads the player's progression.

## Emitted after the save has been reset and the cleared state written to disk.
signal save_cleared

## Emitted just before the game saves, so live state can be recorded into its section.
signal saving

const _SLICE_SCRIPTS := {
	"economy": preload("res://scripts/progression/state/economy_state.gd"),
	"items": preload("res://scripts/progression/state/ball_state.gd"),
	"records": preload("res://scripts/progression/state/records_state.gd"),
	"unlocks": preload("res://scripts/progression/state/unlocks_state.gd"),
	"partners": preload("res://scripts/progression/state/partners_state.gd"),
	"upgrades": preload("res://scripts/progression/state/upgrades_state.gd"),
	"play_rate": preload("res://scripts/progression/state/play_rate_state.gd"),
}

var economy: EconomyState
var items: BallState
var records: RecordsState
var unlocks: UnlocksState
var partners: PartnersState
var upgrades: UpgradesState
var play_rate: PlayRateState

## True for the whole session once it began with no save to load, or its save was cleared.
var is_new_save: bool = false

var _slices: Dictionary[String, SaveSlice] = {}
var _storage: SaveStorage

var _check_seconds: float
var _check_timer: Timer
var _saved_progress := ""
var _write_blocked: bool = false

var _save_locks: int = 0
var _is_closing_save_waiting := false


func _init(check_seconds: float = 1.0) -> void:
	_check_seconds = check_seconds
	_ensure_slices()


func _ready() -> void:
	if _storage == null:
		_storage = FileSaveStorage.new()

	_ensure_slices()
	is_new_save = not load_from_disk()

	_check_timer = Timer.new()
	_check_timer.wait_time = _check_seconds
	_check_timer.autostart = true
	_check_timer.timeout.connect(_save_if_changed)

	add_child(_check_timer)


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST:
		return

	if _save_locks > 0:
		_is_closing_save_waiting = true
	else:
		_save()


## Test seam that swaps the storage backend before _ready() or between operations.
func set_storage(storage: SaveStorage) -> void:
	_storage = storage


## Holds back saving until each lock is released with [method unlock_save].
func lock_save() -> void:
	_save_locks += 1


## Releases one save lock taken by [method lock_save].
func unlock_save() -> void:
	assert(_save_locks > 0, "SaveManager: released a save lock that was never taken")

	_save_locks = maxi(0, _save_locks - 1)

	# Only a closing game saves here, since a finished purchase has yet to hand over its ball.
	if _save_locks == 0 and _is_closing_save_waiting:
		_is_closing_save_waiting = false
		_save()


## Picks the first save that parses to a Dictionary, or null when none does.
static func first_readable_save(primary: String, fallbacks: Array[String]) -> Variant:
	for content: String in [primary] + fallbacks:
		var json := JSON.new()

		if json.parse(content) == OK and json.data is Dictionary:
			return json.data

	return null


## Loads from storage or its rolling backups, updating each slice in place so references stay valid.
func load_from_disk() -> bool:
	var save_data: Variant = first_readable_save(_storage.read(), _storage.read_fallbacks())

	if save_data == null:
		return false

	var data: Dictionary = save_data
	_dispatch_save_dict(data)
	_saved_progress = _progress_text()

	return true


## Clears progression and blocks writes until [method unblock_writes], run after a scene reload.
func clear_save() -> void:
	_write_blocked = true

	for key: String in _slices:
		_slices[key].clear()

	is_new_save = true

	_write_to_disk()

	save_cleared.emit()


## Lets saves write again after [method clear_save].
func unblock_writes() -> void:
	_write_blocked = false


func _save_if_changed() -> void:
	if _progress_text() != _saved_progress:
		_save()


# todo: #662 stamp schema_version and run the migration chain on load at v1.
func _save() -> void:
	if _write_blocked or _save_locks > 0:
		return

	saving.emit()

	_write_to_disk()


# A failed write leaves the last saved progress as it was, so the next check tries again.
func _write_to_disk() -> void:
	if _storage.write(JSON.stringify(_assemble_save_dict())):
		_saved_progress = _progress_text()


# Play time changes every frame, so it is saved with other changes and never causes a save.
func _progress_text() -> String:
	var progress := _assemble_save_dict()
	progress.erase("play_rate")

	return JSON.stringify(progress)


func _assemble_save_dict() -> Dictionary:
	var assembled: Dictionary = {}

	for key: String in _slices:
		assembled[key] = _slices[key].to_save_dict()

	return assembled


func _dispatch_save_dict(data: Dictionary) -> void:
	for key: String in _slices:
		var slice_data: Variant = data.get(key, {})

		if slice_data is Dictionary:
			var slice_dict: Dictionary = slice_data
			_slices[key].apply_save_dict(slice_dict)
		else:
			_slices[key].apply_save_dict({})


func _ensure_slices() -> void:
	if economy == null:
		economy = _SLICE_SCRIPTS["economy"].new()

	if items == null:
		items = _SLICE_SCRIPTS["items"].new()

	if records == null:
		records = _SLICE_SCRIPTS["records"].new()

	if unlocks == null:
		unlocks = _SLICE_SCRIPTS["unlocks"].new()

	if partners == null:
		partners = _SLICE_SCRIPTS["partners"].new()

	if upgrades == null:
		upgrades = _SLICE_SCRIPTS["upgrades"].new()

	if play_rate == null:
		play_rate = _SLICE_SCRIPTS["play_rate"].new()

	_slices = {
		"economy": economy,
		"items": items,
		"records": records,
		"unlocks": unlocks,
		"partners": partners,
		"upgrades": upgrades,
		"play_rate": play_rate,
	}
