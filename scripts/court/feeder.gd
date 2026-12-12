## A court machine the player loads with balls, which serves one each time its dial counts down.

class_name Feeder
extends DropTarget

const _LOADED_BALL_RADIUS: float = 10.0
const _INSET_CLOSE_DELAY_SECONDS: float = 0.35
const _BODY_HEIGHT: float = 112.0
const _BODY_TOP: float = -_BODY_HEIGHT
const _BODY_MIDDLE_LEFT: float = 34.0
const _BODY_MIDDLE_RIGHT: float = 46.0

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

@export_group("Body")
## The chassis, drawn with one bay per tube so the deck always carries the whole row.
@export var body_texture: Texture2D

@export_group("Tubes")
## How many balls stack in one tube of the hopper.
@export var balls_per_tube: int = 3

## The width one tube takes in the row, in pixels.
@export var tube_width: float = 28.0

@export_group("Tube art")
## One glass tube of the hopper.
@export var tube_texture: Texture2D

## The rim that caps each tube.
@export var tube_rim_texture: Texture2D

@export_group("Intakes")
## The socket on the deck that one tube drops into.
@export var intake_texture: Texture2D

## How far the socket rises behind the foot of the tube, in pixels.
@export var intake_overlap: float = 4.0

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
var _starting_drop_width: float = 0.0


func _ready() -> void:
	super._ready()

	serve_timer.timeout.connect(_on_serve_timer_timeout)
	hopper_grab.grabbed.connect(_on_hopper_grabbed)
	BallManager.state_changed.connect(queue_redraw, CONNECT_DEFERRED)
	UpgradeManager.upgrade_level_changed.connect(_on_upgrade_level_changed)

	knob.highest_notch = serve_intervals.size()
	knob.unlocked_notches = serve_intervals.size()
	knob.turned.connect(_on_knob_turned)

	gauge.numbered_marks = serve_intervals
	knob.notch_weights = _notch_weights()

	_take_own_hit_shapes()
	_fit_grab_area()
	_fit_drop_area()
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
	_draw_body()

	var loaded: Array[String] = _loaded_balls()
	var visible_count: int = _visible_count(loaded)

	for tube in _tube_count():
		_draw_tube(tube, loaded, visible_count)


func can_accept(item: HeldBall, world_position: Vector2, _screen_position: Vector2) -> bool:
	var is_returning: bool = item.key == _held_key
	var has_room: bool = is_returning or _loaded_balls().size() < capacity()

	return not item.is_temporary() and has_room and contains_point(world_position)


func capacity() -> int:
	var added_tubes: int = UpgradeManager.get_level(UpgradeManager.FEEDER_CAPACITY_KEY)

	return starting_capacity + added_tubes * balls_per_tube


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


func _tube_count() -> int:
	return ceili(float(capacity()) / balls_per_tube)


# Layout reads the tube width, never the art, so a headless run still holds balls.
func _tube_centre_x(tube: int) -> float:
	return hopper_bottom.position.x + (tube - (_tube_count() - 1) * 0.5) * tube_width


func _tube_top_y() -> float:
	return hopper_bottom.position.y - _LOADED_BALL_RADIUS * (2 * balls_per_tube - 1)


# The foot of the glass, where the socket takes it.
func _tube_bottom_y() -> float:
	return _tube_top_y() + _half_size(tube_texture).y


func _ball_centre(tube: int, slot: int) -> Vector2:
	var centre_y: float = hopper_bottom.position.y - slot * 2.0 * _LOADED_BALL_RADIUS

	return Vector2(_tube_centre_x(tube), centre_y)


func _draw_tube(tube: int, loaded: Array[String], visible_count: int) -> void:
	_draw_centred(tube_texture, _tube_centre_x(tube), _tube_top_y())

	# The socket draws over the glass foot, so the tube reads as dropped into the deck.
	_draw_centred(intake_texture, _tube_centre_x(tube), _tube_bottom_y() - intake_overlap)

	for slot in balls_per_tube:
		var index: int = tube * balls_per_tube + slot

		if index < visible_count:
			_draw_loaded_ball(loaded[index], _ball_centre(tube, slot))

	var rim_height: float = _half_size(tube_rim_texture).y

	_draw_centred(tube_rim_texture, _tube_centre_x(tube), _tube_top_y() - rim_height * 0.5)


func _draw_centred(texture: Texture2D, centre_x: float, top_y: float) -> void:
	var size: Vector2 = _half_size(texture)

	if size == Vector2.ZERO:
		return

	draw_texture_rect(texture, Rect2(Vector2(centre_x - size.x * 0.5, top_y), size), false)


# The row gains a tube with every capacity level, so the chassis gains a bay to match.
func _draw_body() -> void:
	var size: Vector2 = _half_size(body_texture)

	if size == Vector2.ZERO:
		return

	var width: float = _row_width() + size.x - tube_width
	var left: float = -width * 0.5
	var bay: float = width - size.x
	var middle_width: float = _BODY_MIDDLE_RIGHT - _BODY_MIDDLE_LEFT
	var right_width: float = size.x - _BODY_MIDDLE_RIGHT

	_draw_body_slice(
		0.0, _BODY_MIDDLE_LEFT, Rect2(left, _BODY_TOP, _BODY_MIDDLE_LEFT, _BODY_HEIGHT)
	)
	_draw_body_slice(
		_BODY_MIDDLE_LEFT,
		middle_width,
		Rect2(left + _BODY_MIDDLE_LEFT, _BODY_TOP, middle_width + bay, _BODY_HEIGHT)
	)
	_draw_body_slice(
		_BODY_MIDDLE_RIGHT,
		right_width,
		Rect2(left + _BODY_MIDDLE_RIGHT + bay, _BODY_TOP, right_width, _BODY_HEIGHT)
	)


# The body art is at twice its size, so a slice reads its source pixels at half.
func _draw_body_slice(source_start: float, source_width: float, target: Rect2) -> void:
	draw_texture_rect_region(
		body_texture, target, Rect2(source_start * 2.0, 0.0, source_width * 2.0, _BODY_HEIGHT * 2.0)
	)


# CI checks out without the LFS art, so a missing texture draws nothing.
func _half_size(texture: Texture2D) -> Vector2:
	if texture == null:
		return Vector2.ZERO

	return texture.get_size() * 0.5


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


# The scene's shapes are shared resources, so the feeder resizes its own copies.
func _take_own_hit_shapes() -> void:
	hopper_grab.collision_shape.shape = hopper_grab.collision_shape.shape.duplicate()
	_get_collision_shape().shape = _get_collision_shape().shape.duplicate()
	_starting_drop_width = (_get_collision_shape().shape as RectangleShape2D).size.x


func _fit_grab_area() -> void:
	# The grab area spans the ball stack, never the glass, so a headless run still holds balls.
	var tube_height: float = 2.0 * _LOADED_BALL_RADIUS * balls_per_tube
	var grab_rectangle := hopper_grab.collision_shape.shape as RectangleShape2D

	grab_rectangle.size = Vector2(_row_width(), tube_height)
	hopper_grab.position = Vector2(hopper_bottom.position.x, _tube_top_y() + tube_height * 0.5)


func _fit_drop_area() -> void:
	var drop_rectangle := _get_collision_shape().shape as RectangleShape2D

	drop_rectangle.size.x = maxf(_starting_drop_width, _row_width())


func _row_width() -> float:
	return _tube_count() * tube_width


func _on_upgrade_level_changed(_upgrade_key: StringName, _level: int) -> void:
	_fit_grab_area()
	_fit_drop_area()
	queue_redraw()


func _on_knob_turned(_notch: int) -> void:
	_restart_countdown()
