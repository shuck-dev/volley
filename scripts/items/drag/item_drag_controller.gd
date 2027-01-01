## Carries the balls in the player's hand from grab to release.

class_name ItemDragController
extends Node2D

signal pickup_started(ball_key: String)
signal drop_completed(ball_key: String, release_position: Vector2)

# Three in a row with two above, so a full hand held just over the floor still clears it.
const HAND_PLACES: Array[Vector2] = [
	Vector2(0.0, 0.0),
	Vector2(-1.0, 0.0),
	Vector2(1.0, 0.0),
	Vector2(-0.5, -0.87),
	Vector2(0.5, -0.87),
]

## Carries the held balls above the ball kit's layer.
@export var held_layer: CanvasLayer

## The gap between balls held together, in pixels, wide enough that they land apart.
@export var held_ball_spacing: float = 24.0

var _held: Array[HeldBall] = []
var _cursor_motion := CursorMotion.new()
var _mouse_button_down: bool = false

# Instance ids of balls the sweep skips until the cursor leaves them.
var _balls_under_cursor: Array[int] = []

# INF means no press is waiting, either none yet or the last one already chose its ball.
var _press_world_position: Vector2 = Vector2.INF

# Game time, so a fling reads the same whether frames run paced or flat out under tests.
var _elapsed_seconds: float = 0.0


func _ready() -> void:
	if not BallTracker.ball_added.is_connected(_on_tracker_ball_added):
		BallTracker.ball_added.connect(_on_tracker_ball_added)


func _process(delta: float) -> void:
	_elapsed_seconds += delta

	if not is_holding():
		_set_cursor_state(CursorState.State.DEFAULT, _cursor_position())

		return

	var cursor_target: Vector2 = _cursor_position()

	if _mouse_button_down:
		_sweep_up_balls(cursor_target)

	_carry_to(cursor_target)
	_cursor_motion.track(cursor_target, _elapsed_seconds)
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

		# A touch can land far from the last one, and the sweep must not cross the gap between them.
		_restart_motion(_press_world_position)

		return

	# Use the event position so a Camera2D in the venue doesn't break hit-testing.
	attempt_release(_event_world_position(mouse_button), mouse_button.position)


## Picks up an owned ball that the player pressed, false when that press already took a ball.
func grab_pressed(ball_key: String) -> bool:
	return _press_world_position != Vector2.INF and grab(ball_key)


## Picks up an owned ball by its key, freeing its body if it has one.
func grab(ball_key: String) -> bool:
	if not has_room() or is_carrying(ball_key):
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


## Picks up a temporary ball and carries that same ball.
func grab_temporary(ball: Ball) -> bool:
	if not has_room() or ball == null or not is_instance_valid(ball):
		return false

	ball.enter_out_held()

	var home: Node = ball.get_parent()

	if held_layer != null:
		ball.reparent(held_layer)

	_adopt(HeldBall.new(ball.ball_key, ball, true, home))

	return true


## Lets every held ball go, where one that no target accepts keeps following the cursor.
func attempt_release(release_position: Vector2, screen_position: Vector2 = Vector2.INF) -> void:
	var resolved_screen_position: Vector2 = (
		screen_position if screen_position != Vector2.INF else _screen_position()
	)

	var velocity: Vector2 = _cursor_motion.velocity()
	var released: Array[HeldBall] = _held.duplicate()

	for index in released.size():
		var ball: HeldBall = released[index]
		var hand_offset: Vector2 = HAND_PLACES[index] * held_ball_spacing

		var site: DropSite = _find_accepting_site(
			ball, release_position, hand_offset, resolved_screen_position
		)

		if site == null:
			continue

		if site.accept(ball, site.landing_point(release_position, hand_offset), velocity):
			_let_go(ball, release_position)


## Whether the player is holding a ball.
func is_holding() -> bool:
	return not _held.is_empty()


## Whether the ball with this key is in the hand.
func is_carrying(ball_key: String) -> bool:
	return _held.any(func(ball: HeldBall) -> bool: return ball.key == ball_key)


## Whether the hand can take another ball.
func has_room() -> bool:
	return _held.size() < capacity()


## How many balls the hand holds at once, one plus each extra one bought.
func capacity() -> int:
	var bought: int = roundi(UpgradeManager.get_bonus(UpgradeManager.PLUCK_CAPACITY_KEY))

	return mini(1 + bought, HAND_PLACES.size())


## How many of Sam's own balls are in the hand, leaving out an effect's temporary ones.
func count_own_balls() -> int:
	var count := 0

	for ball in _held:
		if not ball.is_temporary():
			count += 1

	return count


# The accepting site with the lowest priority number, or null when none accepts.
func _find_accepting_site(
	ball: HeldBall, cursor_position: Vector2, hand_offset: Vector2, screen_position: Vector2
) -> DropSite:
	var winner: DropSite = null
	var winner_priority: int = 0

	for target: Node in get_tree().get_nodes_in_group(&"drop_targets"):
		var site: DropSite = DropSite.of(target)

		if site == null:
			continue

		var landing_point: Vector2 = site.landing_point(cursor_position, hand_offset)

		if not site.can_accept(ball, landing_point, screen_position):
			continue

		var priority: int = site.priority()

		if winner == null or priority < winner_priority:
			winner = site
			winner_priority = priority

	return winner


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


func _adopt(ball: HeldBall) -> void:
	if not is_holding():
		_restart_motion(_cursor_position())

	_held.append(ball)

	# One press takes one ball, though the hopper, the dog and a loose ball can all hear it.
	_press_world_position = Vector2.INF

	# A shop purchase is adopted once its price streams in, by which time the button may be up.
	_mouse_button_down = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

	pickup_started.emit(ball.key)


func _let_go(ball: HeldBall, release_position: Vector2) -> void:
	_held.erase(ball)

	if not is_holding():
		_cursor_motion.clear()
		_set_cursor_state(CursorState.State.DEFAULT, release_position)

	drop_completed.emit(ball.key, release_position)


func _restart_motion(cursor_position: Vector2) -> void:
	_cursor_motion.clear()
	_cursor_motion.track(cursor_position, _elapsed_seconds)
	_note_balls_under(cursor_position)


func _carry_to(cursor_position: Vector2) -> void:
	for index in _held.size():
		_held[index].follow(cursor_position + HAND_PLACES[index] * held_ball_spacing)


# Tests the whole path since the last frame, so a fast cursor skips no ball.
func _sweep_up_balls(cursor_position: Vector2) -> void:
	var previous_position: Vector2 = _cursor_motion.last_position(cursor_position)
	var crossed: Array[Ball] = _balls_crossed(previous_position, cursor_position)

	# The ball the cursor reached first takes the last place in the hand.
	crossed.sort_custom(
		func(first: Ball, second: Ball) -> bool:
			return (
				first.global_position.distance_squared_to(previous_position)
				< second.global_position.distance_squared_to(previous_position)
			)
	)

	for ball: Ball in crossed:
		if not has_room():
			break

		if not _balls_under_cursor.has(ball.get_instance_id()):
			_grab_live(ball)

	_note_balls_under(cursor_position)


func _note_balls_under(cursor_position: Vector2) -> void:
	_balls_under_cursor.clear()

	for ball: Ball in _balls_crossed(cursor_position, cursor_position):
		_balls_under_cursor.append(ball.get_instance_id())


func _balls_crossed(from: Vector2, to: Vector2) -> Array[Ball]:
	return BallTracker.get_balls().filter(
		func(ball: Ball) -> bool:
			return ball.grab_area != null and ball.grab_area.is_crossed_by(from, to)
	)


func _cursor_position() -> Vector2:
	var viewport: Viewport = get_viewport()

	if viewport == null:
		return global_position

	return PointerTracker.world_position(self)


func _event_world_position(event: InputEventMouseButton) -> Vector2:
	var canvas_transform: Transform2D = get_canvas_transform()

	return canvas_transform.affine_inverse() * event.position


# Raw viewport position, as the Kit lives in a CanvasLayer and hit-tests in screen space.
func _screen_position() -> Vector2:
	var viewport: Viewport = get_viewport()

	if viewport == null:
		return Vector2.ZERO

	return PointerTracker.viewport_position(viewport.get_mouse_position())


func _update_cursor_state(cursor_position: Vector2) -> void:
	var can_drop_any: bool = _held.any(
		func(ball: HeldBall) -> bool:
			return (
				_find_accepting_site(ball, cursor_position, Vector2.ZERO, _screen_position())
				!= null
			)
	)

	_set_cursor_state(
		CursorState.State.CAN_DROP if can_drop_any else CursorState.State.FORBIDDEN, cursor_position
	)


func _set_cursor_state(state: CursorState.State, world_position: Vector2) -> void:
	BallDropOverlay.update_state(state, world_position)


func _on_tracker_ball_added(ball: Ball) -> void:
	if not ball.grabbed.is_connected(_on_live_ball_grabbed):
		ball.grabbed.connect(_on_live_ball_grabbed.bind(ball.ball_key))


func _on_live_ball_grabbed(ball: Ball, _ball_key: String) -> void:
	# Every ball under the press hears it, and only the first to report it chooses what is taken.
	if not has_room() or _press_world_position == Vector2.INF:
		return

	var target: Ball = _nearest_ball_under(_press_world_position, ball)

	if not _grab_live(target) and target != ball:
		_grab_live(ball)


func _grab_live(ball: Ball) -> bool:
	if ball.is_temporary:
		return grab_temporary(ball)

	return grab(ball.ball_key)


# Inflated press circles overlap in a stack, and every one under the cursor hears the press.
func _nearest_ball_under(press_position: Vector2, fallback: Ball) -> Ball:
	# The query searches the default canvas only, so a held ball under a CanvasLayer is no candidate.
	var hit_areas: Array[GrabArea] = GrabArea.pickable_at(get_world_2d(), press_position)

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
