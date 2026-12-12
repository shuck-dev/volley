## A court machine the player loads with balls, which serves them to keep a ball in play.

class_name Feeder
extends DropTarget

## The highest notch the knob turns to before any upgrade, one ball in play per notch.
const STARTING_UNLOCKED_NOTCHES: int = 1

const _LOADED_BALL_RADIUS: float = 10.0
const _HOPPER_SLOTS: int = 3
const _INSET_CLOSE_DELAY_SECONDS: float = 0.35

## What the venue hands the feeder when it places it.
@export var placement_link: PlacementLink

@export_group("Serve")
## Fires each chance to serve.
@export var serve_timer: Timer

## Where a served ball leaves the feeder.
@export var serve_point: Marker2D

@export_group("Hopper")
## Where the first loaded ball shows, with the rest stacked above it.
@export var hopper_bottom: Marker2D

## The press area over the hopper that lifts its top ball out.
@export var hopper_grab: GrabArea

## The colour a loaded ball shows in when its kind has no art.
@export var loaded_ball_colour: Color = Color(0.93, 0.88, 0.74)

@export_group("Dial")
## The magnified view of the feeder's side panel, open while the player hovers.
@export var dial_inset: DialInset

## The gauge that reads how many balls the feeder keeps in play.
@export var gauge: DialGauge

## The knob the player turns to set how many balls the feeder keeps in play.
@export var knob: Knob

var _held_key: String = ""
var _seconds_since_hovered: float = INF
var _is_shut_until_left: bool = false


func _ready() -> void:
	super._ready()

	serve_timer.timeout.connect(serve_if_short)
	hopper_grab.grabbed.connect(_on_hopper_grabbed)
	BallManager.state_changed.connect(queue_redraw, CONNECT_DEFERRED)

	knob.unlocked_notches = STARTING_UNLOCKED_NOTCHES
	knob.turned.connect(_on_knob_turned)

	gauge.highest_mark = knob.highest_notch
	gauge.reading = knob.notch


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


func _draw() -> void:
	var loaded: Array[String] = _loaded_balls()

	for index in mini(loaded.size(), _HOPPER_SLOTS):
		var centre: Vector2 = (
			hopper_bottom.position + Vector2(0.0, -2.0 * _LOADED_BALL_RADIUS * index)
		)

		_draw_loaded_ball(loaded[index], centre)


func can_accept(item: HeldBall, world_position: Vector2, _screen_position: Vector2) -> bool:
	return not item.is_temporary() and contains_point(world_position)


func accept(item: HeldBall, _world_position: Vector2, _gesture_velocity: Vector2) -> bool:
	item.store()

	return BallManager.load_into_feeder(item.key)


## Serves the next loaded ball when fewer balls are in play than the knob is set to.
func serve_if_short() -> void:
	if BallTracker.count_balls_in_play() >= knob.notch:
		return

	var loaded: Array[String] = _loaded_balls()

	if loaded.is_empty():
		return

	# Bringing the ball into play moves it onto the court, which takes it out of the hopper.
	BallTracker.bring_into_play(loaded[0], serve_point.global_position, _serve_velocity())


# A ball lifted out stays loaded until its drop lands, so the hopper skips it meanwhile.
func _loaded_balls() -> Array[String]:
	var loaded: Array[String] = BallManager.get_balls_in(Placement.Location.IN_FEEDER)

	loaded.erase(_held_key)

	return loaded


func _serve_velocity() -> Vector2:
	var speed: float = BallManager.get_default_ball_launch_velocity().length()

	return serve_point.global_position.direction_to(placement_link.aim_point) * speed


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

	var top_key: String = loaded[mini(loaded.size(), _HOPPER_SLOTS) - 1]

	var drag_controller: ItemDragController = placement_link.drag_controller

	if not drag_controller.grab(top_key):
		return

	_held_key = top_key
	drag_controller.drop_completed.connect(_on_drop_completed, CONNECT_ONE_SHOT)

	queue_redraw()


func _on_drop_completed(_ball_key: String, _release_position: Vector2) -> void:
	_held_key = ""

	queue_redraw()


func _on_knob_turned(notch: int) -> void:
	gauge.reading = notch
