extends GutTest

const UpgradeMenuScene: PackedScene = preload("res://scenes/hud/upgrade_menu.tscn")


func test_board_has_node_for_every_registered_upgrade() -> void:
	var menu: UpgradeMenu = autofree(UpgradeMenuScene.instantiate())
	var board: UpgradeBoard = menu.find_child("Board", true, false)
	var keys_on_board: Array[StringName] = []

	for upgrade_node in board.get_nodes():
		keys_on_board.append(upgrade_node.upgrade.key)

	for key: StringName in UpgradeManager.definitions:
		if key == &"personal_best_readout":
			continue  # todo: #1473 put the personal best back on the board with the court scoreboard.

		assert_has(keys_on_board, key, "%s has a node on the board" % key)
