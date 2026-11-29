class_name UpgradeGraph
extends Control

## The window onto the upgrade board: dragging empty space pans the board, and hovering a node shows its card.

@export var board: UpgradeBoard
@export var hover_card: UpgradeHoverCard

var _dragging := false


func _ready() -> void:
	for upgrade_node in board.get_nodes():
		upgrade_node.hovered.connect(_on_node_hovered)
		upgrade_node.unhovered.connect(_on_node_unhovered)

	visibility_changed.connect(centre_on_root)
	centre_on_root.call_deferred()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		accept_event()

		return

	if event is InputEventMouseMotion and _dragging:
		board.position += event.relative
		hover_card.hide()
		accept_event()


func centre_on_root() -> void:
	board.position = size / 2.0


func _on_node_hovered(upgrade_node: UpgradeNode) -> void:
	if _dragging:
		return

	var node_rect := Rect2(board.position + upgrade_node.position, upgrade_node.size)

	hover_card.show_for(upgrade_node.upgrade, node_rect, size)


func _on_node_unhovered(_upgrade_node: UpgradeNode) -> void:
	hover_card.hide()
