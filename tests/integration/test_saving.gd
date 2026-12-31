extends GutTest

const SaveManagerScript: GDScript = preload("res://scripts/progression/save/save_manager.gd")

const TEST_PATH: String = "user://test_saving.json"

const CHECK_SECONDS: float = 0.05
const SAVE_TIMEOUT_SECONDS: float = 1.0
const KITTED_BALL_KEY: String = "ball_alpha_1"
const KITTED_SLOT: int = 1
const SOUL_EARNED: int = 300

var _save_manager: Node


func before_each() -> void:
	_remove_save_files()
	_save_manager = _start_game()


func after_each() -> void:
	_remove_save_files()


func test_reopen_game_and_keep_progress() -> void:
	# A new game always saves once, so progress has to change after that save to prove it is noticed.
	await wait_until(func() -> bool: return FileAccess.file_exists(TEST_PATH), SAVE_TIMEOUT_SECONDS)

	var first_save: String = FileAccess.get_file_as_string(TEST_PATH)

	# The managers write the autoloaded save, so this save's slices take the state they would leave.
	_save_manager.economy.soul_balance = SOUL_EARNED
	_save_manager.items.ball_levels[KITTED_BALL_KEY] = 2
	_save_manager.items.ball_placement[KITTED_BALL_KEY] = Placement.Location.IN_KIT
	_save_manager.items.ball_slot[KITTED_BALL_KEY] = KITTED_SLOT
	_save_manager.upgrades.levels[BallKit.KIT_SIZE_UPGRADE] = 2

	var saved: bool = await wait_until(
		func() -> bool: return FileAccess.get_file_as_string(TEST_PATH) != first_save,
		SAVE_TIMEOUT_SECONDS
	)

	assert_true(saved, "precondition: the changed progress was saved")

	var restarted: Node = _restart_game()

	assert_eq(restarted.economy.soul_balance, SOUL_EARNED, "the soul earned is kept")
	assert_eq(restarted.items.ball_levels.get(KITTED_BALL_KEY), 2, "the ball keeps its level")
	assert_eq(restarted.items.ball_placement.get(KITTED_BALL_KEY), Placement.Location.IN_KIT)
	assert_eq(restarted.items.ball_slot.get(KITTED_BALL_KEY), KITTED_SLOT, "the kitted slot")
	assert_eq(restarted.upgrades.levels.get(BallKit.KIT_SIZE_UPGRADE), 2, "the upgrade is kept")


func _start_game() -> Node:
	var save_manager: Node = SaveManagerScript.new(CHECK_SECONDS)
	save_manager.set_storage(FileSaveStorage.new(TEST_PATH))
	add_child_autofree(save_manager)

	return save_manager


func _restart_game() -> Node:
	_save_manager.free()

	return _start_game()


func _remove_save_files() -> void:
	var paths: Array[String] = [TEST_PATH, TEST_PATH + FileSaveStorage.NEW_SUFFIX]

	for backup_index in range(1, FileSaveStorage.MAX_BACKUPS + 1):
		paths.append("user://test_saving.%d.json" % backup_index)

	for path in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
