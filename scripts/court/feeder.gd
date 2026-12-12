## A court machine the player loads with balls, which serves one each time its dial counts down.

class_name Feeder
extends DropTarget

const _LOADED_BALL_RADIUS: float = 10.0
const _INSET_CLOSE_DELAY_SECONDS: float = 0.35

## What the venue hands the feeder when it places it.
@export var placement_link: PlacementLink

@export_group("Serve")
## Counts down to the next serve.
@export var serve_timer: Timer

## Where a served ball leaves the feeder.
@export var serve_point: Marker2D

## The seconds between serves at each knob notch, slowest first.
@export var serve_intervals: Array[float] = [60.0, 45.0, 30.0, 20.0, 10.0, 1.0]

@export_group("Hopper")
## Where the first loaded ball shows, with the rest stacked above it.
@export var hopper_bottom: Marker2D

## The press area over the hopper that lifts its top ball out.
@export var hopper_grab: GrabArea

## The colour a loaded ball shows in when its kind has no art.
@export var loaded_ball_colour: Color = Color(0.93, 0.88, 0.74)

## How many balls the feeder holds before any capacity upgrade.
@export var starting_capacity: int = 3

@export_group("Tube")
## The glass tube that holds the starting capacity.
@export var tube_texture: Texture2D

## The tube section each capacity level adds on top.
@export var tube_extension_texture: Texture2D

## The rim that caps the tube.
@export var tube_rim_texture: Texture2D

@export_group("Dial")
## The magnified view of the feeder's side panel, open while the player hovers.
@export var dial_inset: DialInset

## The gauge that reads the countdown to the next serve.
@export var gauge: DialGauge

## The knob the player turns to set how often the feeder serves.
@export var knob: Knob

var _held_key: String = ""
var _seconds_since_hovered: float = INF
var _is_shut_until_left: bool = false
var _is_serve_due: bool = false


func _ready() -> void:
	super._ready()

	serve_timer.timeout.connect(_on_serve_timer_timeout)
	hopper_grab.grabbed.connect(_on_hopper_grabbed)
	BallManager.state_changed.connect(queue_redraw, CONNECT_DEFERRED)
	UpgradeManager.upgrade_level_changed.connect(queue_redraw.unbind(2))

	knob.highest_notch = serve_intervals.size()
	knob.unlocked_notches = serve_intervals.size()
	knob.turned.connect(_on_knob_turned)

	gauge.numbered_marks = serve_intervals
	knob.notch_weights = _notch_weights()

	_restart_countdown()


# The inset waits a moment before closing, so the cursor can cross from the feeder to the inset.
func _process(delta: float) -> void:
	var mouse_position: Vector2 = get_global_mouse_position()
	var is_over_interface: bool = get_viewport().gui_get_hovered_control() != null
	var is_holding_ball: bool = (
		placement_link.drag_controller != null and placement_link.drag_controller.is_holding()
	)
	var is_hovered: bool = (
		contains_point(mouse_position) or dial_inset.contains_point(mouse_position)
	)

	# A drop on the feeder ends the hold under the cursor, so the inset waits for it to leave.
	if is_holding_ball:
		_is_shut_until_left = true
	elif not is_hovered:
		_is_shut_until_left = false

	if is_hovered and not is_over_interface and not _is_shut_until_left:
		_seconds_since_hovered = 0.0
	else:
		_seconds_since_hovered += delta

	dial_inset.set_open(
		not _is_shut_until_left and _seconds_since_hovered < _INSET_CLOSE_DELAY_SECONDS
	)

	gauge.reading = serve_timer.time_left

	# The needle rests at zero until a ball is loaded, so the dial reads as ready.
	if _is_serve_due and serve_next():
		_restart_countdown()


func _draw() -> void:
	var loaded: Array[String] = _loaded_balls()

	_draw_tube()

	for index in _visible_count(loaded):
		var centre: Vector2 = (
			hopper_bottom.position + Vector2(0.0, -2.0 * _LOADED_BALL_RADIUS * index)
		)

		_draw_loaded_ball(loaded[index], centre)

	_draw_tube_rim()


func can_accept(item: HeldBall, world_position: Vector2, _screen_position: Vector2) -> bool:
	var is_returning: bool = item.key == _held_key
	var has_room: bool = is_returning or _loaded_balls().size() < capacity()

	return not item.is_temporary() and has_room and contains_point(world_position)


func capacity() -> int:
	return starting_capacity + int(UpgradeManager.get_bonus(UpgradeManager.FEEDER_CAPACITY_KEY))


func accept(item: HeldBall, _world_position: Vector2, _gesture_velocity: Vector2) -> bool:
	item.store()

	return BallManager.load_into_feeder(item.key)


## Serves the next loaded ball, returning whether one was loaded to serve.
func serve_next() -> bool:
	var loaded: Array[String] = _loaded_balls()

	if loaded.is_empty():
		return false

	# Bringing the ball into play moves it onto the court, which takes it out of the hopper.
	BallTracker.bring_into_play(loaded[0], serve_point.global_position, _serve_velocity())

	return true


## The seconds between serves at the knob's current notch.
func serve_interval() -> float:
	return serve_intervals[knob.notch - 1]


# A ball lifted out stays loaded until its drop lands, so the hopper skips it meanwhile.
func _loaded_balls() -> Array[String]:
	var loaded: Array[String] = BallManager.get_balls_in(Placement.Location.IN_FEEDER)

	loaded.erase(_held_key)

	return loaded


# A save from before the cap can hold more balls than fit, so the stack shows only the capacity.
func _visible_count(loaded: Array[String]) -> int:
	return mini(loaded.size(), capacity())


func _serve_velocity() -> Vector2:
	var speed: float = BallManager.get_default_ball_launch_velocity().length()

	return serve_point.global_position.direction_to(placement_link.aim_point) * speed


# The tube holds the starting balls, and each capacity level stacks one ball-tall section on it.
func _draw_tube() -> void:
	_draw_tube_piece(tube_texture, _tube_top_y())

	for level in _extension_count():
		var section_top: float = _tube_top_y() - _ball_height() * (level + 1)

		_draw_tube_piece(tube_extension_texture, section_top)


func _draw_tube_rim() -> void:
	var rim_height: float = tube_rim_texture.get_size().y * 0.5

	_draw_tube_piece(tube_rim_texture, _rim_y() - rim_height * 0.5)


# The art is drawn at twice its size, so it shows at half its pixels, centred on the hopper.
func _draw_tube_piece(texture: Texture2D, top_y: float) -> void:
	var size: Vector2 = texture.get_size() * 0.5
	var top_left := Vector2(hopper_bottom.position.x - size.x * 0.5, top_y)

	draw_texture_rect(texture, Rect2(top_left, size), false)


func _rim_y() -> float:
	return _tube_top_y() - _extension_count() * _ball_height()


func _tube_top_y() -> float:
	return hopper_bottom.position.y - _LOADED_BALL_RADIUS * (2 * starting_capacity - 1)


func _extension_count() -> int:
	return capacity() - starting_capacity


func _ball_height() -> float:
	return 2.0 * _LOADED_BALL_RADIUS


func _draw_loaded_ball(ball_key: String, centre: Vector2) -> void:
	var art: Texture2D = BallSlot.icon_for(ball_key)

	if art == null:
		draw_circle(centre, _LOADED_BALL_RADIUS, loaded_ball_colour)

		return

	var extent := Vector2.ONE * _LOADED_BALL_RADIUS

	draw_texture_rect(art, Rect2(centre - extent, extent * 2.0), false)


func _on_hopper_grabbed(_area: GrabArea) -> void:
	var loaded: Array[String] = _loaded_balls()

	if loaded.is_empty():
		return

	var top_key: String = loaded[_visible_count(loaded) - 1]

	var drag_controller: ItemDragController = placement_link.drag_controller

	if not drag_controller.grab(top_key):
		return

	_held_key = top_key
	drag_controller.drop_completed.connect(_on_drop_completed, CONNECT_ONE_SHOT)

	queue_redraw()


func _on_drop_completed(_ball_key: String, _release_position: Vector2) -> void:
	_held_key = ""

	queue_redraw()


func _notch_weights() -> Array[float]:
	var weights: Array[float] = []

	for interval in serve_intervals:
		weights.append(DialGauge.scale_weight(interval, gauge.numbered_marks))

	return weights


func _restart_countdown() -> void:
	var interval: float = serve_interval()

	_is_serve_due = false
	serve_timer.start(interval)


func _on_serve_timer_timeout() -> void:
	_is_serve_due = true


func _on_knob_turned(_notch: int) -> void:
	_restart_countdown()
