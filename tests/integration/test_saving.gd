extends GutTest

const SaveManagerScript: GDScript = preload("res://scripts/progression/save/save_manager.gd")

const TEST_PATH: String = "user://test_saving.json"

const BACKUPS: Array[String] = [
	"user://test_saving.1.json", "user://test_saving.2.json", "user://test_saving.3.json"
]

const AUTOSAVE_INTERVAL_SECONDS: float = 0.05
const AUTOSAVE_TIMEOUT_SECONDS: float = 1.0
const KITTED_BALL_KEY: String = "ball_alpha_1"
const KITTED_SLOT: int = 1
const SOUL_EARNED: int = 300

var _save_manager: Node


func before_each() -> void:
	_remove_save_files()
	_save_manager = _start_game()


func after_each() -> void:
	_remove_save_files()


func test_autosave_and_restart_game() -> void:
	# The managers write the autoloaded save, so this save's slices take the state they would leave.
	_save_manager.economy.soul_balance = SOUL_EARNED
	_save_manager.items.ball_levels[KITTED_BALL_KEY] = 2
	_save_manager.items.ball_placement[KITTED_BALL_KEY] = Placement.Location.IN_KIT
	_save_manager.items.ball_slot[KITTED_BALL_KEY] = KITTED_SLOT
	_save_manager.upgrades.levels[BallKit.KIT_SIZE_UPGRADE] = 2

	var autosaved: bool = await wait_until(
		func() -> bool: return FileAccess.file_exists(TEST_PATH), AUTOSAVE_TIMEOUT_SECONDS
	)

	assert_true(autosaved, "precondition: the autosave timer wrote the save")

	var restarted: Node = _restart_game()

	assert_eq(restarted.economy.soul_balance, SOUL_EARNED, "the soul earned is kept")
	assert_eq(restarted.items.ball_levels.get(KITTED_BALL_KEY), 2, "the ball keeps its level")
	assert_eq(restarted.items.ball_placement.get(KITTED_BALL_KEY), Placement.Location.IN_KIT)
	assert_eq(restarted.items.ball_slot.get(KITTED_BALL_KEY), KITTED_SLOT, "the kitted slot")
	assert_eq(restarted.upgrades.levels.get(BallKit.KIT_SIZE_UPGRADE), 2, "the upgrade is kept")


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
