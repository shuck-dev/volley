class_name UpgradeBoard
extends Control

## Lays its UpgradeNode children out in rings around its origin, root at the centre, and draws the edges between them.

## Distance between one ring of the graph and the next.
@export var ring_spacing := 170.0

@export var live_edge_color := Color(0.71, 0.475, 0.122, 1.0)
@export var live_edge_width := 4.0
@export var locked_edge_color := Color(0.706, 0.733, 0.702, 1.0)
@export var locked_edge_width := 2.0
@export var locked_edge_dash := 3.0

## Gap between a node's rim and the end of an edge.
@export var edge_gap := 6.0

var _upgrade_manager: UpgradeManager


func _ready() -> void:
	if _upgrade_manager == null:
		_upgrade_manager = UpgradeManager

	_upgrade_manager.upgrade_level_changed.connect(queue_redraw.unbind(2))
	arrange.call_deferred()


func _draw() -> void:
	var nodes_by_key := _nodes_by_key()

	for upgrade_node: UpgradeNode in nodes_by_key.values():
		var required: StringName = upgrade_node.upgrade.required_upgrade

		if not nodes_by_key.has(required):
			continue

		var parent_node: UpgradeNode = nodes_by_key[required]
		var direction: Vector2 = (upgrade_node.get_centre() - parent_node.get_centre()).normalized()
		var from := parent_node.get_centre() + direction * (parent_node.get_radius() + edge_gap)
		var to: Vector2 = (
			upgrade_node.get_centre() - direction * (upgrade_node.get_radius() + edge_gap)
		)

		if _is_live(parent_node, upgrade_node):
			draw_line(from, to, live_edge_color, live_edge_width, true)
		else:
			draw_dashed_line(
				from, to, locked_edge_color, locked_edge_width, locked_edge_dash, true, true
			)


func arrange() -> void:
	var nodes_by_key := _nodes_by_key()
	var children_by_key := _children_by_key(nodes_by_key)

	for upgrade_node: UpgradeNode in nodes_by_key.values():
		if nodes_by_key.has(upgrade_node.upgrade.required_upgrade):
			continue

		_place(upgrade_node, 0, -PI, PI, children_by_key)

	queue_redraw()


func get_nodes() -> Array[UpgradeNode]:
	var upgrade_nodes: Array[UpgradeNode] = []

	for child in get_children():
		if child is UpgradeNode:
			upgrade_nodes.append(child)

	return upgrade_nodes


func _place(
	upgrade_node: UpgradeNode,
	depth: int,
	start_angle: float,
	end_angle: float,
	children_by_key: Dictionary[StringName, Array]
) -> void:
	var angle := (start_angle + end_angle) / 2.0
	var centre := Vector2.from_angle(angle) * depth * ring_spacing

	upgrade_node.position = centre - upgrade_node.size / 2.0

	var children: Array = children_by_key.get(upgrade_node.upgrade.key, [])
	var total_leaves := 0

	for child: UpgradeNode in children:
		total_leaves += _leaf_count(child, children_by_key)

	var child_start := start_angle

	for child: UpgradeNode in children:
		var span := (end_angle - start_angle) * _leaf_count(child, children_by_key) / total_leaves

		_place(child, depth + 1, child_start, child_start + span, children_by_key)
		child_start += span


func _leaf_count(upgrade_node: UpgradeNode, children_by_key: Dictionary[StringName, Array]) -> int:
	var children: Array = children_by_key.get(upgrade_node.upgrade.key, [])

	if children.is_empty():
		return 1

	var leaves := 0

	for child: UpgradeNode in children:
		leaves += _leaf_count(child, children_by_key)

	return leaves


func _is_live(parent_node: UpgradeNode, upgrade_node: UpgradeNode) -> bool:
	return (
		_upgrade_manager.get_level(parent_node.upgrade.key) > 0
		and upgrade_node.get_look() != UpgradeNode.Look.LOCKED
	)


func _children_by_key(
	nodes_by_key: Dictionary[StringName, UpgradeNode]
) -> Dictionary[StringName, Array]:
	var children_by_key: Dictionary[StringName, Array] = {}

	for upgrade_node: UpgradeNode in nodes_by_key.values():
		var required: StringName = upgrade_node.upgrade.required_upgrade

		if not nodes_by_key.has(required):
			continue

		if not children_by_key.has(required):
			children_by_key[required] = []

		children_by_key[required].append(upgrade_node)

	return children_by_key


func _nodes_by_key() -> Dictionary[StringName, UpgradeNode]:
	var nodes_by_key: Dictionary[StringName, UpgradeNode] = {}

	for upgrade_node: UpgradeNode in get_nodes():
		nodes_by_key[upgrade_node.upgrade.key] = upgrade_node

	return nodes_by_key
