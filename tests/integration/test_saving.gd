extends GutTest

const SaveManagerScript: GDScript = preload("res://scripts/progression/save/save_manager.gd")

const TEST_PATH: String = "user://test_saving.json"

const BACKUPS: Array[String] = [
	"user://test_saving.1.json", "user://test_saving.2.json", "user://test_saving.3.json"
]

const AUTOSAVE_INTERVAL_SECONDS: float = 0.05
const AUTOSAVE_TIMEOUT_SECONDS: float = 1.0
const KITTED_BALL_KEY: String = "ball_alpha_1"

var _save_manager: Node


func before_each() -> void:
	_remove_save_files()
	_save_manager = _start_game()


func after_each() -> void:
	_remove_save_files()


func test_progress_survives_a_restart_after_an_autosave() -> void:
	_save_manager.economy.soul_balance = 300
	_save_manager.items.ball_placement[KITTED_BALL_KEY] = Placement.Location.IN_KIT

	var autosaved: bool = await wait_until(
		func() -> bool: return FileAccess.file_exists(TEST_PATH), AUTOSAVE_TIMEOUT_SECONDS
	)

	assert_true(autosaved, "precondition: the autosave timer wrote the save")

	var restarted: Node = _restart_game()

	assert_eq(restarted.economy.soul_balance, 300)
	assert_eq(restarted.items.ball_placement.get(KITTED_BALL_KEY), Placement.Location.IN_KIT)


func test_a_first_start_with_no_save_is_a_new_save() -> void:
	assert_true(_save_manager.is_new_save)


func test_a_restart_from_a_written_save_is_not_a_new_save() -> void:
	_save_manager.save()

	var restarted: Node = _restart_game()

	assert_false(restarted.is_new_save, "an existing save keeps what it has")


func test_clearing_the_save_starts_a_new_save() -> void:
	_save_manager.save()

	var restarted: Node = _restart_game()
	restarted.clear_save()

	assert_true(restarted.is_new_save)


func _start_game() -> Node:
	var save_manager: Node = SaveManagerScript.new(AUTOSAVE_INTERVAL_SECONDS)
	save_manager.set_storage(FileSaveStorage.new(TEST_PATH))
	add_child_autofree(save_manager)

	return save_manager


func _restart_game() -> Node:
	_save_manager.free()

	return _start_game()


func _remove_save_files() -> void:
	for path: String in [TEST_PATH, TEST_PATH + ".tmp"] + BACKUPS:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
