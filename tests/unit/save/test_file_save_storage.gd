extends GutTest

const TEST_PATH := "user://test_save_data.json"
const SET_ASIDE := "user://test_save_data.json.incoming"
const BACKUP_1 := "user://test_save_data.1.json"
const BACKUP_2 := "user://test_save_data.2.json"
const BACKUP_3 := "user://test_save_data.3.json"

var _storage: FileSaveStorage


func before_each() -> void:
	_storage = FileSaveStorage.new(TEST_PATH, 0.0)
	_remove_all()


func after_each() -> void:
	_remove_all()


func test_write_creates_primary_file() -> void:
	assert_true(_storage.write("one"))
	assert_eq(_storage.read(), "one")


func test_read_returns_empty_when_no_file() -> void:
	assert_eq(_storage.read(), "")


func test_write_moves_primary_to_backup_one_when_two_saves_are_written() -> void:
	_storage.write("one")
	_storage.write("two")

	assert_eq(_storage.read(), "two")
	assert_eq(_read_raw(BACKUP_1), "one")


func test_write_shifts_backups_when_three_saves_are_written() -> void:
	_storage.write("one")
	_storage.write("two")
	_storage.write("three")

	assert_eq(_storage.read(), "three")
	assert_eq(_read_raw(BACKUP_1), "two")
	assert_eq(_read_raw(BACKUP_2), "one")


func test_write_fills_all_three_backup_slots_when_four_saves_are_written() -> void:
	_storage.write("one")
	_storage.write("two")
	_storage.write("three")
	_storage.write("four")

	assert_eq(_storage.read(), "four")
	assert_eq(_read_raw(BACKUP_1), "three")
	assert_eq(_read_raw(BACKUP_2), "two")
	assert_eq(_read_raw(BACKUP_3), "one")


func test_write_drops_oldest_backup_when_five_saves_are_written() -> void:
	_storage.write("one")
	_storage.write("two")
	_storage.write("three")
	_storage.write("four")
	_storage.write("five")

	assert_eq(_storage.read(), "five")
	assert_eq(_read_raw(BACKUP_1), "four")
	assert_eq(_read_raw(BACKUP_2), "three")
	assert_eq(_read_raw(BACKUP_3), "two")
	assert_false(
		FileAccess.file_exists(
			BACKUP_3.get_basename().get_basename() + ".4." + BACKUP_3.get_extension()
		),
		"no fourth backup slot should exist",
	)


func test_write_keeps_older_backup_when_saves_come_within_backup_gap() -> void:
	var storage := FileSaveStorage.new(TEST_PATH, 60.0)

	storage.write("one")
	storage.write("two")
	storage.write("three")

	assert_eq(storage.read(), "three")
	assert_eq(storage.read_fallbacks(), ["one"] as Array[String])


func test_read_fallbacks_empty_when_no_backups() -> void:
	assert_eq(_storage.read_fallbacks(), [] as Array[String])


func test_read_fallbacks_returns_backups_newest_first() -> void:
	_storage.write("one")
	_storage.write("two")
	_storage.write("three")

	assert_eq(_storage.read_fallbacks(), ["two", "one"] as Array[String])


func test_read_fallbacks_finds_last_save_first_when_game_closed_mid_write() -> void:
	_storage.write("one")
	_storage.write("two")
	DirAccess.rename_absolute(TEST_PATH, SET_ASIDE)

	assert_eq(_storage.read(), "")
	assert_eq(_storage.read_fallbacks(), ["two", "one"] as Array[String])


func test_write_clears_set_aside_save_when_two_saves_follow() -> void:
	_storage.write("one")
	DirAccess.rename_absolute(TEST_PATH, SET_ASIDE)
	_storage.write("two")
	_storage.write("three")

	assert_eq(_storage.read(), "three")
	assert_false(FileAccess.file_exists(SET_ASIDE))


func _remove_all() -> void:
	for path in [TEST_PATH, SET_ASIDE, BACKUP_1, BACKUP_2, BACKUP_3, TEST_PATH + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _read_raw(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)

	if file == null:
		return ""

	return file.get_as_text()
