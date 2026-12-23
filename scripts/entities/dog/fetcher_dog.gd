## A dog that fetches or catches balls out of play, and takes them to the feeder or next to Sam.

class_name FetcherDog
extends Node2D

signal errand_changed(errand: Errand)

enum Errand { IDLE, TO_BALL, PICKING_UP, CATCHING, CARRYING }

## What the venue hands the dog when it places it.
@export var placement_link: PlacementLink

## The sprite that plays the dog's animations.
@export var sprite: AnimatedSprite2D

## The balls the dog carries, the newest held in its mouth.
@export var carried: CarriedBalls

@export_group("Errands")
## Moves the dog to a ball, a drop-off or its rest point.
@export var walker: Walker

## Delivers the balls the dog carries.
@export var courier: Courier

## Finds a ball the dog can catch.
@export var catcher: Catcher

@export_group("Waiting")
## How far past its reach a ball the dog waits under may drift before the dog moves again.
@export var wait_slack: float = 24.0

var _errand: Errand = Errand.IDLE
var _target: Ball
var _lifting_ball: Ball
var _is_waiting: bool = false


func _ready() -> void:
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.frame_changed.connect(_on_frame_changed)
	carried.pressed.connect(_on_carried_pressed)

	sprite.play(&"rest")


func _physics_process(delta: float) -> void:
	if _can_catch() and _catch_ball():
		return

	match _errand:
		Errand.IDLE:
			if not _look_for_ball() and walker.walk_home(delta):
				sprite.play(&"rest")

		Errand.TO_BALL:
			_go_to_ball(delta)

		Errand.CARRYING:
			if walker.walk_to(courier.destination().x, delta):
				courier.deliver(carried)
				_set_errand(Errand.IDLE)


func _set_errand(errand: Errand) -> void:
	var has_changed: bool = errand != _errand

	_errand = errand

	match errand:
		Errand.IDLE:
			_target = null

		Errand.TO_BALL:
			_is_waiting = false

		Errand.PICKING_UP:
			carried.hide()

			if _target.sprite != null:
				_lifting_ball = _target

			sprite.play(&"pick_up")

		Errand.CATCHING:
			_target = null

			sprite.play(&"catch")

		Errand.CARRYING:
			_target = null

	if has_changed:
		errand_changed.emit(errand)


func _can_catch() -> bool:
	match _errand:
		Errand.PICKING_UP, Errand.CATCHING:
			return false

		Errand.IDLE when walker.is_home():
			return false

	return courier.has_room_in_trip(carried)


func _catch_ball() -> bool:
	var ball: Ball = catcher.ball_at_mouth()

	if ball == null or _stays_on_stack(ball):
		return false

	_take_in_mouth(ball)
	_set_errand(Errand.CATCHING)

	return true


func _take_in_mouth(ball: Ball) -> void:
	ball.hide_art()
	carried.hold(ball)

	# A ball saved as loose in the venue comes back after a reload during the trip.
	BallManager.mark_loose_in_venue(ball.ball_key, ball.global_position)
	BallTracker.release_ball(ball.ball_key)


func _look_for_ball() -> bool:
	var fetchable: Array[Ball] = []
	var positions: Array[Vector2] = []

	fetchable.assign(BallTracker.get_balls().filter(_is_wanted))

	for ball: Ball in fetchable:
		positions.append(ball.global_position)

	var index: int = FetchPlanner.nearest_ball(global_position.x, positions)

	if index < 0:
		return false

	_target = fetchable[index]
	_set_errand(Errand.TO_BALL)

	return true


func _is_wanted(ball: Ball) -> bool:
	return _is_fetchable(ball) and not _stays_on_stack(ball)


# Without feeder room the dog restacks next to Sam, so only balls already on the stack stay put.
func _stays_on_stack(ball: Ball) -> bool:
	return courier.feeder_room() == 0 and BallTracker.is_on_stack(ball)


func _go_to_ball(delta: float) -> void:
	if not _can_fetch_target():
		_continue_trip()

		return

	var ball_x: float = _target.global_position.x
	var is_loose: bool = BallTracker.is_loose(_target)

	var holds_still: bool = FetchPlanner.holds_still(
		_is_waiting, is_loose, walker.stray_from(ball_x), walker.reach + wait_slack
	)

	if not holds_still:
		_is_waiting = walker.run_to_ball(ball_x, delta)

	if not _is_waiting:
		return

	if is_loose:
		_set_errand(Errand.PICKING_UP)
	else:
		sprite.play(&"idle")


func _can_fetch_target() -> bool:
	return (
		is_instance_valid(_target)
		and BallTracker.get_balls().has(_target)
		and _is_fetchable(_target)
	)


func _is_fetchable(ball: Ball) -> bool:
	return FetchPlanner.is_fetchable(ball.play_state, ball.is_temporary)


func _continue_trip() -> void:
	if carried.is_empty():
		_set_errand(Errand.IDLE)

		return

	if courier.has_room_in_trip(carried) and _look_for_ball():
		return

	_set_errand(Errand.CARRYING)


func _release_lifting_ball() -> void:
	if is_instance_valid(_lifting_ball):
		_lifting_ball.sprite.position = Vector2.ZERO

	_lifting_ball = null


# The head is down on the pick-up's first frame and lifts after it, so the ball rises with it.
func _on_frame_changed() -> void:
	if _errand != Errand.PICKING_UP or sprite.frame == 0:
		return

	carried.show()

	if is_instance_valid(_lifting_ball):
		_lifting_ball.sprite.global_position = carried.mouth_global_position()


func _on_animation_finished() -> void:
	match _errand:
		Errand.PICKING_UP:
			_finish_pick_up()
			_continue_trip()

		Errand.CATCHING:
			_continue_trip()


func _finish_pick_up() -> void:
	if not _can_fetch_target():
		_release_lifting_ball()

		return

	_take_in_mouth(_target)

	_lifting_ball = null


func _on_carried_pressed() -> void:
	if _errand == Errand.PICKING_UP or carried.is_empty():
		return

	var drag_controller: ItemDragController = placement_link.drag_controller

	if drag_controller == null or not drag_controller.grab(carried.mouth_ball_key()):
		return

	carried.release_mouth_ball()

	if _errand == Errand.CARRYING:
		_continue_trip()
