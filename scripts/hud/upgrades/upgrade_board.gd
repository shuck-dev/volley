## The upgrade graph's nodes and edges, laid out in rings.

class_name UpgradeBoard
extends Control

@export_group("Ring")
## Distance in pixels between one ring of the graph and the next.
@export var ring_spacing := 170.0

@export_group("Live edge")
## Colour of an edge from an owned upgrade to an unlocked one.
@export var live_edge_colour := Color(0.71, 0.475, 0.122, 1.0)

## Width of a live edge in pixels.
@export var live_edge_width := 4.0

@export_group("Locked edge")
## Colour of a locked edge.
@export var locked_edge_colour := Color(0.706, 0.733, 0.702, 1.0)

## Width of a locked edge in pixels.
@export var locked_edge_width := 2.0

## Dash length of a locked edge in pixels.
@export var locked_edge_dash := 3.0

@export_group("Edge")
## Gap in pixels between a node's rim and the end of an edge.
@export var edge_gap := 6.0


func _ready() -> void:
	UpgradeManager.upgrade_level_changed.connect(queue_redraw.unbind(2))
	UpgradeManager.upgrade_revealed.connect(queue_redraw.unbind(1))
	arrange()


func _draw() -> void:
	var nodes_by_key := _nodes_by_key()

	for upgrade_node: UpgradeNode in nodes_by_key.values():
		var required: StringName = upgrade_node.upgrade.required_upgrade

		if not nodes_by_key.has(required) or not upgrade_node.visible:
			continue

		var parent_node: UpgradeNode = nodes_by_key[required]
		var direction: Vector2 = (upgrade_node.get_centre() - parent_node.get_centre()).normalized()
		var from := parent_node.get_centre() + direction * (parent_node.get_radius() + edge_gap)

		var to: Vector2 = (
			upgrade_node.get_centre() - direction * (upgrade_node.get_radius() + edge_gap)
		)

		if _is_live(parent_node, upgrade_node):
			draw_line(from, to, live_edge_colour, live_edge_width, true)
		else:
			draw_dashed_line(
				from, to, locked_edge_colour, locked_edge_width, locked_edge_dash, true, true
			)


## Fans the nodes out in rings from each root upgrade, children sharing their parent's arc.
func arrange() -> void:
	var nodes_by_key := _nodes_by_key()
	var children_by_key := _children_by_key(nodes_by_key)

	for upgrade_node: UpgradeNode in nodes_by_key.values():
		if nodes_by_key.has(upgrade_node.upgrade.required_upgrade):
			continue

		_place(upgrade_node, 0, -PI, PI, children_by_key)

	queue_redraw()


## Returns the upgrade nodes among the board's children, ignoring any other child.
func get_nodes() -> Array[UpgradeNode]:
	var upgrade_nodes: Array[UpgradeNode] = []

	upgrade_nodes.assign(
		get_children().filter(func(child: Node) -> bool: return child is UpgradeNode)
	)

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

	var fan_start := start_angle
	var fan_end := end_angle

	# A wider fan lets the next ring wrap back past this node, so its edges cross towards the centre.
	if depth > 0:
		var widest_fan := 2.0 * acos(float(depth) / (depth + 1))

		if fan_end - fan_start > widest_fan:
			fan_start = angle - widest_fan / 2.0
			fan_end = angle + widest_fan / 2.0

	var child_start := fan_start

	for child: UpgradeNode in children:
		var span := (fan_end - fan_start) * _leaf_count(child, children_by_key) / total_leaves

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
		UpgradeManager.get_level(parent_node.upgrade.key) > 0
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

		var siblings: Array = children_by_key.get_or_add(required, [])
		siblings.append(upgrade_node)

	return children_by_key


func _nodes_by_key() -> Dictionary[StringName, UpgradeNode]:
	var nodes_by_key: Dictionary[StringName, UpgradeNode] = {}

	for upgrade_node: UpgradeNode in get_nodes():
		nodes_by_key[upgrade_node.upgrade.key] = upgrade_node

	return nodes_by_key
