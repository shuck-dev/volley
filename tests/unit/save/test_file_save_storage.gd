extends GutTest

const TEST_PATH := "user://test_save_data.json"
const NEW_SAVE_PATH := "user://test_save_data.json.tmp"

var _storage: FileSaveStorage


func before_each() -> void:
	_storage = FileSaveStorage.new(TEST_PATH, 0.0)
	_remove_all()


func after_each() -> void:
	_remove_all()


func test_storage_reads_back_last_save_written() -> void:
	_storage.write("one")

	var written: bool = _storage.write("two")

	assert_true(written)
	assert_eq(_storage.read(), "two")


func test_storage_keeps_five_newest_backups_when_seven_saves_are_written() -> void:
	var newest_first: Array[String] = ["six", "five", "four", "three", "two"]

	for content: String in ["one", "two", "three", "four", "five", "six", "seven"]:
		_storage.write(content)

	assert_eq(_storage.read_fallbacks(), newest_first)


func test_storage_keeps_older_backup_when_saves_come_within_backup_gap() -> void:
	var storage := FileSaveStorage.new(TEST_PATH, 60.0)
	var first_save: Array[String] = ["one"]

	storage.write("one")
	storage.write("two")
	storage.write("three")

	assert_eq(storage.read(), "three")
	assert_eq(storage.read_fallbacks(), first_save)


func test_backup_gap_is_ten_times_longer_for_each_older_backup() -> void:
	assert_eq(FileSaveStorage.backup_gap(1, 10.0), 10.0)
	assert_eq(FileSaveStorage.backup_gap(2, 10.0), 100.0)
	assert_eq(FileSaveStorage.backup_gap(5, 10.0), 100000.0)


func test_storage_offers_new_save_first_when_game_closed_before_renaming_it() -> void:
	var new_save_then_backup: Array[String] = ["two", "one"]

	_storage.write("one")
	_storage.write("two")
	DirAccess.rename_absolute(TEST_PATH, NEW_SAVE_PATH)

	assert_eq(_storage.read(), "")
	assert_eq(_storage.read_fallbacks(), new_save_then_backup)


func test_storage_keeps_new_save_as_backup_when_game_closed_before_renaming_it() -> void:
	var recovered_save_then_backup: Array[String] = ["two", "one"]

	_storage.write("one")
	_storage.write("two")
	DirAccess.rename_absolute(TEST_PATH, NEW_SAVE_PATH)
	_storage.write("three")

	assert_eq(_storage.read(), "three")
	assert_eq(_storage.read_fallbacks(), recovered_save_then_backup)


func _remove_all() -> void:
	var paths: Array[String] = [TEST_PATH, NEW_SAVE_PATH]

	for backup_index in range(1, FileSaveStorage.MAX_BACKUPS + 1):
		paths.append("user://test_save_data.%d.json" % backup_index)

	for path in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
