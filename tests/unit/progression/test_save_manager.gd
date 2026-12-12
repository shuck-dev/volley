extends GutTest

const SaveManagerScript: GDScript = preload("res://scripts/progression/save/save_manager.gd")

const BACKUP_SOUL_BALANCE: int = 100

var load_result_cases: Array = (
	ParameterFactory
	. named_parameters(
		["primary", "expected"],
		[
			["", false],  # no save content at all: a new save
			["{}", true],  # a readable save: not a new save
		]
	)
)


class StubStorage:
	extends SaveStorage

	var primary: String
	var backups: Array[String]

	func _init(primary_content: String, backup_contents: Array[String]) -> void:
		primary = primary_content
		backups = backup_contents

	func read() -> String:
		return primary

	func read_fallbacks() -> Array[String]:
		return backups


func test_corrupt_primary_loads_the_backup() -> void:
	var blob := JSON.stringify(
		{"economy": {"soul_balance": BACKUP_SOUL_BALANCE, "total_soul_earned": BACKUP_SOUL_BALANCE}}
	)
	var save_manager := _make_save_manager("", [blob])

	var loaded: bool = save_manager.load_from_disk()

	assert_true(loaded)
	assert_eq(save_manager.economy.soul_balance, BACKUP_SOUL_BALANCE)


func test_load_reports_whether_any_save_content_was_found(
	p = use_parameters(load_result_cases)
) -> void:
	var save_manager := _make_save_manager(p.primary, [])

	assert_eq(save_manager.load_from_disk(), p.expected)


func _make_save_manager(primary: String, backups: Array[String]) -> Node:
	var save_manager: Node = autofree(SaveManagerScript.new())
	save_manager.set_storage(StubStorage.new(primary, backups))

	return save_manager
