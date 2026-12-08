extends Node

## Emitted after the save has been reset and the cleared state written to disk.
signal save_cleared

const _SLICE_SCRIPTS := {
	"economy": preload("res://scripts/progression/state/economy_state.gd"),
	"items": preload("res://scripts/progression/state/ball_state.gd"),
	"records": preload("res://scripts/progression/state/records_state.gd"),
	"unlocks": preload("res://scripts/progression/state/unlocks_state.gd"),
	"partners": preload("res://scripts/progression/state/partners_state.gd"),
	"upgrades": preload("res://scripts/progression/state/upgrades_state.gd"),
	"catalogue": preload("res://scripts/progression/state/catalogue_state.gd"),
}

var economy: EconomyState
var items: BallState
var records: RecordsState
var unlocks: UnlocksState
var partners: PartnersState
var upgrades: UpgradesState
var catalogue: CatalogueState

## True for the whole session once it began with no save to load, or its save was cleared.
var is_new_save: bool = false

var _slices: Dictionary[String, SaveSlice] = {}
var _storage: SaveStorage

var _autosave_interval: float
var _autosave_timer: Timer
var _write_blocked: bool = false

## Counts the holders currently blocking save.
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


## Test seam: swap the storage backend before _ready() or between operations.
func set_storage(storage: SaveStorage) -> void:
	_storage = storage


# todo: #662 stamp schema_version and run the migration chain on load at v1.
## Saves game, a no-op while writes are blocked by a pending clear.
func save() -> void:
	if _write_blocked:
		return

	if _save_locks > 0:
		return

	_write_to_disk()


## Lock save processing, make sure to call [method unlock_save] after.
func lock_save() -> void:
	_save_locks += 1


## Unlock save processing, make sure to call [method lock_save] before.
func unlock_save() -> void:
	assert(_save_locks > 0, "SaveManager: released a save lock that was never taken")

	_save_locks = maxi(0, _save_locks - 1)


## Loads from storage, falling back to rolling backups if primary fails to parse.
## Mutates each slice in place so cached refs across the project stay valid.
func load_from_disk() -> bool:
	if _apply_loaded_content(_storage.read()):
		return true

	var fallbacks: Variant = _storage.read_fallbacks()

	if fallbacks is Array:
		for content: Variant in fallbacks:
			if not content is String:
				continue

			var text: String = content

			if _apply_loaded_content(text):
				return true

	return false


func _write_to_disk() -> bool:
	return _storage.write(JSON.stringify(_assemble_save_dict()))


func _apply_loaded_content(content: String) -> bool:
	if content == "":
		return false

	var parsed: Variant = JSON.parse_string(content)

	if not parsed is Dictionary:
		return false

	var data: Dictionary = parsed
	_dispatch_save_dict(data)

	return true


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


## Clears progression and blocks writes until unblock_writes().
## Call it with `call_deferred` after reload_current_scene.
func clear_save() -> void:
	_write_blocked = true

	if _autosave_timer != null:
		_autosave_timer.stop()

	for key: String in _slices:
		_slices[key].clear()

	is_new_save = true

	_write_to_disk()

	save_cleared.emit()


## Resumes normal save behaviour after clear_save().
func unblock_writes() -> void:
	_write_blocked = false

	if _autosave_timer != null:
		_autosave_timer.start()


# Save on quit, unless mid-block.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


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

	if catalogue == null:
		catalogue = _SLICE_SCRIPTS["catalogue"].new()

	_slices = {
		"economy": economy,
		"items": items,
		"records": records,
		"unlocks": unlocks,
		"partners": partners,
		"upgrades": upgrades,
		"catalogue": catalogue,
	}
