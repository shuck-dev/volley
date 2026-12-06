class_name ItemDragController
extends Node2D

signal pickup_started(ball_key: String)
signal drop_completed(ball_key: String, release_position: Vector2)

const CURSOR_SAMPLE_WINDOW: float = 0.08


class CursorSample:
	var time := 0.0
	var position := Vector2.ZERO


## Carries the held ball above the ball kit's layer, without which it stays in the world.
@export var held_layer: CanvasLayer

var _held: HeldBall = null
var _cursor_samples: Array[CursorSample] = []
var _mouse_button_down: bool = false

# INF means no press is waiting: none yet, or the last one already chose its ball.
var _press_world_position: Vector2 = Vector2.INF

# Game time, so a fling reads the same whether frames run paced or flat out under tests.
var _elapsed_seconds: float = 0.0


func _ready() -> void:
	if not BallTracker.ball_added.is_connected(_on_tracker_ball_added):
		BallTracker.ball_added.connect(_on_tracker_ball_added)


func _process(delta: float) -> void:
	_elapsed_seconds += delta

	if _held == null:
		_set_cursor_state(CursorState.State.DEFAULT, _cursor_position())

		return

	var cursor_target: Vector2 = _cursor_position()
	_held.follow(cursor_target)
	_track_cursor_motion(cursor_target)
	_update_cursor_state(cursor_target)

	if not _mouse_button_down:
		attempt_release(cursor_target, _screen_position())


func _input(event: InputEvent) -> void:
	var mouse_button := event as InputEventMouseButton

	if mouse_button == null:
		return

	if mouse_button.button_index != MOUSE_BUTTON_LEFT:
		return

	_mouse_button_down = mouse_button.pressed

	if mouse_button.pressed:
		_press_world_position = _event_world_position(mouse_button)

	if mouse_button.pressed or _held == null:
		return

	# Use the event position so a Camera2D in the venue doesn't break hit-testing.
	attempt_release(_event_world_position(mouse_button), mouse_button.position)


## Grabs an owned ball, freeing any live body so only the key is carried.
func grab(ball_key: String) -> bool:
	if _held != null:
		return false

	if BallManager.get_level(ball_key) <= 0:
		return false

	var definition: BallDefinition = BallManager.get_item(ball_key)

	if definition == null or definition.scene == null:
		return false

	BallTracker.release_ball(ball_key)
	BallManager.clear_loose_in_venue(ball_key)

	_adopt(HeldBall.new(ball_key, _build_proxy(definition, ball_key), false))

	return true


## Grabs a tracker-temporary ball (e.g. a Goop split), which is carried rather than respawned.
func grab_temporary(ball: Ball) -> bool:
	if _held != null or ball == null or not is_instance_valid(ball):
		return false

	ball.enter_out_held()

	var home: Node = ball.get_parent()

	if held_layer != null:
		ball.reparent(held_layer)

	_adopt(HeldBall.new(ball.ball_key, ball, true, home))

	return true


## Returns false when no target accepts, so the held item keeps following the cursor.
func attempt_release(release_position: Vector2, screen_position: Vector2 = Vector2.INF) -> bool:
	if _held == null:
		return false

	var resolved_screen_position: Vector2 = (
		screen_position if screen_position != Vector2.INF else _screen_position()
	)

	var target: Node = find_accepting_target(release_position, resolved_screen_position)

	if target == null:
		return false

	var ball_key: String = _held.key

	# todo: #1414 give DropTarget and ControlDropTarget one typed contract, they share a duck-typed one only.
	@warning_ignore("unsafe_method_access")
	var accepted: bool = target.accept(_held, release_position, _compute_release_velocity())

	if not accepted:
		return false

	_finalise_gesture(ball_key, release_position)

	return true


func find_accepting_target(world_position: Vector2, screen_position: Vector2 = Vector2.INF) -> Node:
	if _held == null:
		return null

	var resolved_screen_position: Vector2 = (
		screen_position if screen_position != Vector2.INF else _screen_position()
	)
	var winner: Node = null
	var winner_priority: int = 0

	for target: Node in get_tree().get_nodes_in_group(&"drop_targets"):
		# Targets share only a duck-typed contract, see attempt_release.
		@warning_ignore("unsafe_method_access")
		var accepts: bool = target.can_accept(_held, world_position, resolved_screen_position)

		if not accepts:
			continue

		# Targets share only a duck-typed contract, see attempt_release.
		@warning_ignore("unsafe_property_access")
		var priority: int = target.drop_priority

		if winner == null or priority < winner_priority:
			winner = target
			winner_priority = priority

	return winner


## A frozen stand-in that follows the cursor while the real ball does not exist.
func _build_proxy(definition: BallDefinition, ball_key: String) -> Node2D:
	var proxy := Node2D.new()
	proxy.name = "HeldToken_%s" % ball_key

	var ball_instance: Ball = definition.scene.instantiate()

	proxy.add_child(ball_instance)

	ball_instance.enter_stored()

	var current_scene: Node = get_tree().current_scene

	if held_layer != null:
		held_layer.add_child(proxy)
	elif current_scene != null:
		current_scene.add_child(proxy)
	else:
		add_child(proxy)

	proxy.global_position = _cursor_position()

	return proxy


func _adopt(item: HeldBall) -> void:
	_held = item
	_cursor_samples.clear()
	_track_cursor_motion(_cursor_position())

	# A shop purchase is adopted once its price streams in, by which time the button may be up.
	_mouse_button_down = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

	pickup_started.emit(item.key)


func _finalise_gesture(ball_key: String, release_position: Vector2) -> void:
	_held = null
	_cursor_samples.clear()
	_set_cursor_state(CursorState.State.DEFAULT, release_position)

	drop_completed.emit(ball_key, release_position)


func _track_cursor_motion(sample_position: Vector2) -> void:
	var sample := CursorSample.new()
	sample.time = _elapsed_seconds
	sample.position = sample_position

	_cursor_samples.append(sample)

	while _cursor_samples.size() > 1:
		var oldest: CursorSample = _cursor_samples[0]

		if _elapsed_seconds - oldest.time > CURSOR_SAMPLE_WINDOW:
			_cursor_samples.remove_at(0)
		else:
			break


func _compute_release_velocity() -> Vector2:
	if _cursor_samples.size() < 2:
		return BallManager.get_default_ball_launch_velocity()

	var first: CursorSample = _cursor_samples[0]
	var last: CursorSample = _cursor_samples[_cursor_samples.size() - 1]
	var time_delta: float = last.time - first.time

	if time_delta <= 0.0:
		return BallManager.get_default_ball_launch_velocity()

	var pos_delta: Vector2 = last.position - first.position
	var velocity: Vector2 = pos_delta / time_delta

	if velocity.length() < 1.0:
		return BallManager.get_default_ball_launch_velocity()

	return velocity


func _cursor_position() -> Vector2:
	var viewport: Viewport = get_viewport()

	if viewport == null:
		return global_position

	return get_global_mouse_position()


func _event_world_position(event: InputEventMouseButton) -> Vector2:
	var canvas_transform: Transform2D = get_canvas_transform()

	return canvas_transform.affine_inverse() * event.position


## Raw viewport position, since the Kit lives in a CanvasLayer and hit-tests in screen space.
func _screen_position() -> Vector2:
	var viewport: Viewport = get_viewport()

	if viewport == null:
		return Vector2.ZERO

	return viewport.get_mouse_position()


func _update_cursor_state(world_position: Vector2) -> void:
	var state: CursorState.State = _derive_cursor_state(world_position)
	_set_cursor_state(state, world_position)


func _derive_cursor_state(world_position: Vector2) -> CursorState.State:
	if _held == null:
		return CursorState.State.DEFAULT

	if find_accepting_target(world_position) != null:
		return CursorState.State.CAN_DROP

	return CursorState.State.FORBIDDEN


func _set_cursor_state(state: CursorState.State, world_position: Vector2) -> void:
	BallDropOverlay.update_state(state, world_position)


func _on_tracker_ball_added(ball: Ball) -> void:
	if not ball.grabbed.is_connected(_on_live_ball_grabbed):
		ball.grabbed.connect(_on_live_ball_grabbed.bind(ball.ball_key))


func _on_live_ball_grabbed(ball: Ball, _ball_key: String) -> void:
	if _held != null:
		return

	var target: Ball = _nearest_ball_under(_press_world_position, ball)

	_press_world_position = Vector2.INF

	if not _grab_live(target) and target != ball:
		_grab_live(ball)


func _grab_live(ball: Ball) -> bool:
	if ball.is_temporary:
		return grab_temporary(ball)

	return grab(ball.ball_key)


# Inflated press circles overlap in a stack, and every one under the cursor hears the press.
func _nearest_ball_under(press_position: Vector2, fallback: Ball) -> Ball:
	if press_position == Vector2.INF:
		return fallback

	# The query searches the default canvas only, so a held ball under a CanvasLayer is never a candidate.
	var query := PhysicsPointQueryParameters2D.new()
	query.position = press_position
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var hit_areas: Array[GrabArea] = []

	for hit: Dictionary in get_world_2d().direct_space_state.intersect_point(query):
		var collider: Object = hit["collider"]
		var grab_area := collider as GrabArea

		if grab_area != null and grab_area.input_pickable:
			hit_areas.append(grab_area)

	var nearest: Ball = fallback
	var nearest_distance: float = fallback.global_position.distance_squared_to(press_position)

	for candidate in BallTracker.get_balls():
		if candidate.freeze or not hit_areas.has(candidate.grab_area):
			continue

		var distance: float = candidate.global_position.distance_squared_to(press_position)

		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance

	return nearest
