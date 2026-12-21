## A court machine the player loads with balls, which serves one each time its dial counts down.

class_name Feeder
extends DropTarget

## Emitted when a loaded ball leaves the hopper for the court, with its key.
signal served(ball_key: String)

## Emitted when wear breaks the feeder.
signal broke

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

@export_group("Wear")
## How long the knob can sit on its fastest notch before the feeder breaks, in seconds.
@export var seconds_at_full_speed_to_break: float = 10.0

## How many knob turns in quick succession break the feeder.
@export var quick_turns_to_break: int = 10

## The span quick turns fall within to break the feeder, in seconds.
@export var quick_turn_window_seconds: float = 2.0

## The sparks thrown off the chassis.
@export var break_spark: CPUParticles2D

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

## One glass tube of the hopper.
@export var tube_texture: Texture2D

## The rim that caps each tube.
@export var tube_rim_texture: Texture2D

@export_group("Dial")
## The magnified view of the feeder's side panel.
@export var dial_inset: DialInset

## The gauge that reads the countdown to the next serve.
@export var gauge: DialGauge

## The knob the player turns to set how often the feeder serves.
@export var knob: Knob

## How long the needle takes to swing back up from zero to the set interval, in seconds.
@export_range(0.05, 5.0, 0.05, "or_greater") var needle_return_seconds: float = 0.6

var _hopper := HopperLayout.new()
var _painter := HopperPainter.new()
var _held_key: String = ""
var _seconds_since_hovered: float = INF
var _is_shut_until_left: bool = false
var _is_serve_due: bool = false
var _starting_drop_width: float = 0.0
var _wear: FeederWear


func _ready() -> void:
	super._ready()

	assert(starting_capacity >= 1 and balls_per_tube >= 1, "a feeder needs a tube of slots")

	serve_timer.timeout.connect(_on_serve_timer_timeout)
	hopper_grab.grabbed.connect(_on_hopper_grabbed)
	BallManager.state_changed.connect(queue_redraw, CONNECT_DEFERRED)
	UpgradeManager.upgrade_level_changed.connect(_on_upgrade_level_changed)

	knob.highest_notch = serve_intervals.size()
	_refresh_unlocked_notches()
	knob.turned.connect(_on_knob_turned)

	gauge.numbered_marks = serve_intervals
	knob.notch_weights = _notch_weights()

	_wear = FeederWear.new(
		seconds_at_full_speed_to_break, quick_turns_to_break, quick_turn_window_seconds
	)

	_painter.body_texture = body_texture
	_painter.tube_texture = tube_texture
	_painter.tube_rim_texture = tube_rim_texture
	_painter.loaded_ball_colour = loaded_ball_colour

	_take_own_hit_shapes()
	_fit_hopper()
	_restart_countdown()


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

	# The inset waits a moment before closing, so the cursor can cross from the feeder to the inset.
	if is_hovered and not is_over_interface and not _is_shut_until_left:
		_seconds_since_hovered = 0.0
	else:
		_seconds_since_hovered += delta

	dial_inset.set_open(
		not _is_shut_until_left and _seconds_since_hovered < _INSET_CLOSE_DELAY_SECONDS
	)

	_swing_needle(delta)

	if _can_break() and _wear.run_for(delta, knob.notch == knob.highest_notch):
		_break()

	# The needle rests at zero until a ball is loaded and Sam has capacity, so the dial reads as ready.
	if _is_serve_due and not LevitationCapacity.is_full(_held_count()) and serve_next():
		_restart_countdown()


func _unhandled_input(event: InputEvent) -> void:
	# The knob is a child, so its own handler sees a press on the dial first and handles it.
	var mouse_button := event as InputEventMouseButton

	if mouse_button == null or not mouse_button.pressed:
		return

	var mouse_position: Vector2 = get_global_mouse_position()
	var is_over_hopper: bool = _hopper.grab_rect().has_point(to_local(mouse_position))

	# A press over the hopper lifts a ball out, so only a scroll turns the knob there.
	var is_hopper_press: bool = is_over_hopper and mouse_button.button_index == MOUSE_BUTTON_LEFT

	if is_hopper_press or not contains_point(mouse_position):
		return

	if knob.turn_from_press(mouse_button.button_index, mouse_position):
		get_viewport().set_input_as_handled()


func _draw() -> void:
	var loaded: Array[String] = _loaded_balls()

	_painter.paint(self, _hopper, loaded, _visible_count(loaded))


## Whether an owned ball released over the feeder fits, or is the one lifted out of it.
func can_accept(item: HeldBall, world_position: Vector2, _screen_position: Vector2) -> bool:
	var is_returning: bool = item.key == _held_key
	var has_room: bool = is_returning or room() > 0

	return not item.is_temporary() and has_room and contains_point(world_position)


## Returns how many balls the feeder holds, including the capacity upgrades bought.
func capacity() -> int:
	var added_tubes: int = roundi(UpgradeManager.get_bonus(UpgradeManager.FEEDER_CAPACITY_KEY))

	return starting_capacity + added_tubes * balls_per_tube


## How many more balls fit before the feeder is full.
func room() -> int:
	return maxi(capacity() - _loaded_balls().size(), 0)


## Loads the released ball into the feeder, returning whether the feeder kept it.
func accept(item: HeldBall, _world_position: Vector2, _gesture_velocity: Vector2) -> bool:
	item.store()

	return BallManager.load_into_feeder(item.key)


## Serves the next loaded ball, returning whether one was loaded to serve.
func serve_next() -> bool:
	var loaded: Array[String] = _loaded_balls()

	if loaded.is_empty():
		return false

	BallTracker.bring_into_play(loaded[0], serve_point.global_position, _serve_velocity())

	served.emit(loaded[0])

	return true


## The seconds between serves at the knob's current notch.
func serve_interval() -> float:
	return serve_intervals[knob.notch - 1]


func _loaded_balls() -> Array[String]:
	var loaded: Array[String] = BallManager.get_balls_in(Placement.Location.IN_FEEDER)

	# A ball lifted out stays loaded until its drop lands, so the hopper skips it meanwhile.
	loaded.erase(_held_key)

	return loaded


# A save from before the cap can hold more balls than fit, so the stack shows only the capacity.
func _visible_count(loaded: Array[String]) -> int:
	return mini(loaded.size(), capacity())


func _serve_velocity() -> Vector2:
	var speed: float = BallManager.get_serve_velocity().length()

	return serve_point.global_position.direction_to(placement_link.aim_point) * speed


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


# A ball the player carries is still Sam's, so it holds one of his levitation slots.
func _held_count() -> int:
	var drag_controller: ItemDragController = placement_link.drag_controller

	var is_holding_own_ball: bool = (
		drag_controller != null and drag_controller.is_holding_own_ball()
	)

	return 1 if is_holding_own_ball else 0


# A restarted countdown is a jump up, so the needle swings back to it rather than snapping.
func _swing_needle(delta: float) -> void:
	var max_rise: float = serve_timer.wait_time / needle_return_seconds * delta

	gauge.reading = DialGauge.next_reading(gauge.reading, serve_timer.time_left, max_rise)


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


func _fit_hopper() -> void:
	_hopper.capacity = capacity()
	_hopper.balls_per_tube = balls_per_tube
	_hopper.tube_width = tube_width
	_hopper.foot = hopper_bottom.position

	_fit_hit_shapes()
	_fit_body_ends()


func _fit_hit_shapes() -> void:
	var grab_rect: Rect2 = _hopper.grab_rect()
	var grab_rectangle := hopper_grab.collision_shape.shape as RectangleShape2D
	var drop_rectangle := _get_collision_shape().shape as RectangleShape2D

	grab_rectangle.size = grab_rect.size
	hopper_grab.position = grab_rect.get_center()
	drop_rectangle.size.x = maxf(_starting_drop_width, _hopper.body_width())


# The dial cap and the serve mouth are painted on the chassis ends, so they move as it grows.
func _fit_body_ends() -> void:
	serve_point.position = _hopper.serve_mouth()
	dial_inset.dial_point.position = _hopper.dial_cap()
	dial_inset.follow_marker()


func _has_broken() -> bool:
	return UpgradeManager.is_revealed(UpgradeManager.FEED_RATE_KEY)


func _can_break() -> bool:
	return not UpgradeManager.is_maxed(UpgradeManager.FEED_RATE_KEY)


func _refresh_unlocked_notches() -> void:
	knob.unlocked_notches = FeederWear.unlocked_notches(
		_has_broken(),
		UpgradeManager.get_level(UpgradeManager.FEED_RATE_KEY),
		serve_intervals.size()
	)


# Breaking reveals Feed Rate on the board, so the reveal is also the record that it broke.
func _break() -> void:
	_wear.clear()

	UpgradeManager.reveal(UpgradeManager.FEED_RATE_KEY)

	_refresh_unlocked_notches()
	knob.spring_back()
	break_spark.restart()

	_restart_countdown()

	broke.emit()


func _on_upgrade_level_changed(upgrade_key: StringName, _level: int) -> void:
	match upgrade_key:
		UpgradeManager.FEEDER_CAPACITY_KEY:
			_fit_hopper()
			queue_redraw()

		UpgradeManager.FEED_RATE_KEY:
			_refresh_unlocked_notches()


func _on_knob_turned(_notch: int) -> void:
	if _can_break() and _wear.record_turn(Time.get_ticks_msec() / 1000.0):
		_break()

		return

	_restart_countdown()
