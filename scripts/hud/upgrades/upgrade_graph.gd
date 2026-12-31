## A draggable view of the upgrade board.

class_name UpgradeGraph
extends Control

## The upgrade graph's nodes and edges.
@export var board: UpgradeBoard

## The upgrade detail card that follows the hovered node.
@export var hover_card: UpgradeHoverCard

var _dragging := false


func _ready() -> void:
	for upgrade_node in board.get_nodes():
		upgrade_node.hovered.connect(_on_node_hovered)
		upgrade_node.unhovered.connect(_on_node_unhovered)

	visibility_changed.connect(centre_on_root)
	centre_on_root.call_deferred()


func _gui_input(event: InputEvent) -> void:
	var mouse_button := event as InputEventMouseButton

	if mouse_button != null and mouse_button.button_index == MOUSE_BUTTON_LEFT:
		_dragging = mouse_button.pressed
		accept_event()

		return

	var mouse_motion := event as InputEventMouseMotion

	if mouse_motion != null and _dragging:
		board.position += mouse_motion.relative
		hover_card.hide()
		accept_event()


## Pans the board so its origin sits at the middle of the graph.
func centre_on_root() -> void:
	board.position = size / 2.0


func _on_node_hovered(upgrade_node: UpgradeNode) -> void:
	if _dragging:
		return

	var node_rect := Rect2(board.position + upgrade_node.position, upgrade_node.size)

	hover_card.show_for(upgrade_node.upgrade, node_rect, size)


func _on_node_unhovered(_upgrade_node: UpgradeNode) -> void:
	hover_card.hide()
