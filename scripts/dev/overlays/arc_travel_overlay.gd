class_name ArcTravelOverlay
extends Node2D

const ARC_COLOR := Color(0.4, 0.9, 0.4)
const LINE_WIDTH := 1.5
const ENVELOPE_COLOUR := Color(0.4, 0.9, 0.4, 0.3)
const DASH_LENGTH := 6.0
const DASH_GAP := 4.0
const ARC_ALPHAS := [0.15, 0.3, 0.5]
const MAX_ARCS := 3

var dev_visible: bool = false

var _arcs_by_ball_id: Dictionary[int, BallArcs] = {}


class BallArcs:
	extends RefCounted

	var current: Array[Vector2] = []
	var completed: Array[Array] = []


func _ready() -> void:
	z_index = 4095
	top_level = true
	visible = false


func set_dev_visible(value: bool) -> void:
	dev_visible = value
	visible = value

	if value:
		queue_redraw()


func _process(_delta: float) -> void:
	if not dev_visible:
		return

	var live_ids: Array[int] = []

	for ball: Ball in BallTracker.get_balls():
		if not is_instance_valid(ball):
			continue

		var id := ball.get_instance_id()
		live_ids.append(id)

		var in_arc := ball.play_state == Ball.PlayState.PLAY_ARC

		if not _arcs_by_ball_id.has(id):
			_arcs_by_ball_id[id] = BallArcs.new()

		var entry: BallArcs = _arcs_by_ball_id[id]

		if in_arc:
			entry.current.append(ball.global_position)
		elif not entry.current.is_empty():
			entry.completed.append(entry.current)

			if entry.completed.size() > MAX_ARCS:
				entry.completed.pop_front()

			entry.current = []

	for id: int in _arcs_by_ball_id.keys():
		if not live_ids.has(id):
			_arcs_by_ball_id.erase(id)

	queue_redraw()


func _draw() -> void:
	for entry: BallArcs in _arcs_by_ball_id.values():
		for arc_idx: int in range(entry.completed.size()):
			var arc: Array = entry.completed[arc_idx]

			if arc.size() < 2:
				continue

			var alpha: float = (
				ARC_ALPHAS[arc_idx]
				if arc_idx < ARC_ALPHAS.size()
				else ARC_ALPHAS[ARC_ALPHAS.size() - 1]
			)
			var colour := Color(0.4, 0.9, 0.4, alpha)

			for i in range(arc.size() - 1):
				var from_point: Vector2 = arc[i]
				var to_point: Vector2 = arc[i + 1]
				var a: Vector2 = _project_to_canvas(from_point)
				var b: Vector2 = _project_to_canvas(to_point)
				draw_line(a, b, colour, LINE_WIDTH)

		var current: Array[Vector2] = entry.current
		var curr_sz: int = current.size()

		if curr_sz >= 2:
			for i in range(curr_sz - 1):
				var a: Vector2 = _project_to_canvas(current[i])
				var b: Vector2 = _project_to_canvas(current[i + 1])
				var alpha: float = float(i) / float(curr_sz)
				var colour := Color(0.4, 0.9, 0.4, alpha)
				draw_line(a, b, colour, LINE_WIDTH)

	var all_positions: Array[Vector2] = []

	for entry: BallArcs in _arcs_by_ball_id.values():
		for arc: Array in entry.completed:
			for p: Vector2 in arc:
				all_positions.append(p)

		for p: Vector2 in entry.current:
			all_positions.append(p)

	if all_positions.size() < 2:
		return

	var live_ball: Ball = null

	for ball: Ball in BallTracker.get_balls():
		if is_instance_valid(ball):
			live_ball = ball
			break

	if live_ball == null:
		return

	var apex_y: float = live_ball.bound_y - live_ball.arc_height_max
	var min_x: float = all_positions[0].x
	var max_x: float = all_positions[0].x

	for p: Vector2 in all_positions:
		if p.x < min_x:
			min_x = p.x

		if p.x > max_x:
			max_x = p.x

	var left: Vector2 = _project_to_canvas(Vector2(min_x, apex_y))
	var right: Vector2 = _project_to_canvas(Vector2(max_x, apex_y))
	var sx: float = left.x
	var ex: float = right.x
	var y: float = left.y
	var direction: float = signf(ex - sx)
	var d: float = sx

	while absf(d - ex) > DASH_LENGTH * 0.5:
		var dash_end: float = d + direction * DASH_LENGTH

		if (direction > 0 and dash_end > ex) or (direction < 0 and dash_end < ex):
			dash_end = ex

		draw_line(Vector2(d, y), Vector2(dash_end, y), ENVELOPE_COLOUR, 1.0)
		d = dash_end + direction * DASH_GAP

		if (direction > 0 and d > ex) or (direction < 0 and d < ex):
			break


func _project_to_canvas(world_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * world_pos
