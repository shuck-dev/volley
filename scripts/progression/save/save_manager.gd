extends Node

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
	"session": preload("res://scripts/progression/state/session_state.gd"),
	"play_rate": preload("res://scripts/progression/state/play_rate_state.gd"),
}

var economy: EconomyState
var items: BallState
var records: RecordsState
var unlocks: UnlocksState
var partners: PartnersState
var upgrades: UpgradesState
var session: SessionState
var play_rate: PlayRateState

## True for the whole session once it began with no save to load, or its save was cleared.
var is_new_save: bool = false

var _slices: Dictionary[String, SaveSlice] = {}
var _storage: SaveStorage

var _autosave_interval: float
var _autosave_timer: Timer
var _write_blocked: bool = false

var _save_locks: int = 0


func _init(autosave_interval: float = 10.0) -> void:
	_autosave_interval = autosave_interval
	_ensure_slices()


func _ready() -> void:
	if _storage == null:
		_storage = FileSaveStorage.new()

	_ensure_slices()
	is_new_save = not load_from_disk()

	_autosave_timer = Timer.new()
	_autosave_timer.wait_time = _autosave_interval
	_autosave_timer.autostart = true
	_autosave_timer.timeout.connect(save)

	add_child(_autosave_timer)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


## Test seam that swaps the storage backend before _ready() or between operations.
func set_storage(storage: SaveStorage) -> void:
	_storage = storage


# todo: #662 stamp schema_version and run the migration chain on load at v1.
## Saves the game, skipping while a pending clear blocks writes or a save lock is held.
func save() -> void:
	if _write_blocked:
		return

	if _save_locks > 0:
		return

	saving.emit()

	_write_to_disk()


## Blocks saving until each lock is released with [method unlock_save].
func lock_save() -> void:
	_save_locks += 1


## Releases one save lock taken by [method lock_save].
func unlock_save() -> void:
	assert(_save_locks > 0, "SaveManager: released a save lock that was never taken")

	_save_locks = maxi(0, _save_locks - 1)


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

	return true


## Clears progression and blocks writes until [method unblock_writes], run after a scene reload.
func clear_save() -> void:
	_write_blocked = true

	if _autosave_timer != null:
		_autosave_timer.stop()

	for key: String in _slices:
		_slices[key].clear()

	is_new_save = true

	_write_to_disk()

	save_cleared.emit()


## Lets saves write again and restarts autosave after [method clear_save].
func unblock_writes() -> void:
	_write_blocked = false

	if _autosave_timer != null:
		_autosave_timer.start()


func _write_to_disk() -> bool:
	return _storage.write(JSON.stringify(_assemble_save_dict()))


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

	if session == null:
		session = _SLICE_SCRIPTS["session"].new()

	if play_rate == null:
		play_rate = _SLICE_SCRIPTS["play_rate"].new()

	_slices = {
		"economy": economy,
		"items": items,
		"records": records,
		"unlocks": unlocks,
		"partners": partners,
		"upgrades": upgrades,
		"session": session,
		"play_rate": play_rate,
	}
