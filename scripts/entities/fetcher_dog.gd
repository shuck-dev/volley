## A dog that fetches balls resting on the floor into the feeder, or next to Sam without one.

class_name FetcherDog
extends Node2D

enum Errand { IDLE, TO_BALL, PICKING_UP, CARRYING }

## What the venue hands the dog when it places it.
@export var placement_link: PlacementLink

## The dog's walk, run, rest, carry and pick-up animations.
@export var sprite: AnimatedSprite2D

## Where the mouth sits ahead of the dog's feet, which the held ball rides on.
@export var mouth: Marker2D

## How far the carried ball rises and falls with the walk, in the dog's own pixels.
@export var bob_amplitude: float = 0.8

## The fetched ball drawn in the dog's mouth.
@export var carried: Sprite2D

@export_group("Movement")
## How fast the dog walks, in pixels per second.
@export var walk_speed: float = 220.0

## How much faster than its walk the dog runs while it is after a ball.
@export var run_speed_scale: float = 1.75

## How close the dog walks to a ball or a drop-off before it stops.
@export var reach: float = 12.0

## How far past its reach a ball the dog waits under may drift before the dog moves again.
@export var wait_slack: float = 24.0

@export_group("Rest")
## How small the dog draws once it settles out of the way.
@export var rest_scale: float = 0.55

## The layer the settled dog draws on, behind the other placed items.
@export var rest_z_index: int = -2

## How long the dog takes to stand back up, in seconds.
@export var settle_time: float = 0.35

var _errand: Errand = Errand.IDLE
var _target: Ball
var _mouth_ball: Ball
var _is_waiting: bool = false
var _carried_keys: Array[String] = []
var _home: Vector2
var _facing: float = 1.0
var _standing_scale: Vector2
var _standing_z_index: int
var _settled: bool = false
var _settle_tween: Tween
var _rest_start_distance: float = 0.0
var _rest_start_scale: Vector2


func _ready() -> void:
	_home = global_position
	_standing_scale = scale
	_standing_z_index = z_index

	carried.hide()
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.frame_changed.connect(_on_frame_changed)

	_face(1.0)
	sprite.play(&"rest")


# Removing the dog mid-lift would otherwise leave the ball's art floating at its mouth.
func _exit_tree() -> void:
	_drop_from_mouth()


func _physics_process(delta: float) -> void:
	match _errand:
		Errand.IDLE:
			if not _look_for_ball():
				_rest(delta)

		Errand.TO_BALL:
			_walk_to_ball(delta)

		Errand.CARRYING:
			_carry(delta)


func _look_for_ball() -> bool:
	var out_at_rest: Array[Ball] = []
	var positions: Array[Vector2] = []

	out_at_rest.assign(BallTracker.get_balls().filter(_is_out_at_rest))

	for ball: Ball in out_at_rest:
		positions.append(ball.global_position)

	# Without feeder room the dog restacks next to Sam, so only balls already on the stack stay put.
	var clearance: float = BallTracker.COURT_BALL_SPAWN_STACK_OFFSET if _feeder_room() == 0 else 0.0
	var index: int = FetchPlanner.nearest_fetchable(
		global_position.x, positions, BallTracker.get_court_ball_spawn(), clearance
	)

	if index < 0:
		return false

	_target = out_at_rest[index]
	_errand = Errand.TO_BALL
	_is_waiting = false

	_face(_target.global_position.x - global_position.x)
	_settle(false)
	_play(_chase_animation())

	return true


func _rest(delta: float) -> void:
	var to_home: Vector2 = _home - global_position
	var distance: float = to_home.length()

	if distance <= reach:
		_play(&"rest")
		_settle(true)

		return

	_play(&"walk")
	_face(to_home.x)

	if _rest_start_distance <= 0.0:
		_rest_start_distance = distance
		_kill_settle()
		_rest_start_scale = scale

	var progress: float = 1.0 - distance / _rest_start_distance

	scale = _rest_start_scale.lerp(_standing_scale * rest_scale, progress)
	global_position = global_position.move_toward(_home, walk_speed * delta)


func _walk_to_ball(delta: float) -> void:
	if not _is_out_at_rest(_target):
		_continue_trip()

		return

	var ball_x: float = _target.global_position.x
	var stray: float = absf(_mouth_lands_on(ball_x) - global_position.x)
	var is_loose: bool = BallTracker.is_loose(_target)

	if not FetchPlanner.holds_still(_is_waiting, is_loose, stray, reach + wait_slack):
		# Facing the ball, never the standoff it implies, or the two chase each other frame to frame.
		_face(ball_x - global_position.x)

		if not _walk_to(_mouth_lands_on(ball_x), delta):
			_is_waiting = false
			_play(_chase_animation())

			return

	if not is_loose:
		_is_waiting = true
		_play(&"idle")

		return

	_errand = Errand.PICKING_UP

	_reach_for_ball(_target)
	sprite.play(&"pick_up")


func _carry(delta: float) -> void:
	var drop_off_x: float = _drop_off_position().x

	_face(drop_off_x - global_position.x)

	var has_arrived: bool = _walk_to(drop_off_x, delta)

	if not has_arrived:
		_play(&"carry_walk")

		return

	_deliver_carried_balls()
	_go_idle()


func _walk_to(target_x: float, delta: float) -> bool:
	var target := Vector2(target_x, _floor_y())
	var to_target: Vector2 = target - global_position

	if to_target.length() <= reach:
		return true

	global_position = global_position.move_toward(target, _speed() * delta)

	return false


# The dog's foot position that puts its mouth over `ball_x`.
func _mouth_lands_on(ball_x: float) -> float:
	return ball_x - mouth.position.x * _facing


# Faces the dog along `direction`, carrying its mouth with it.
func _face(direction: float) -> void:
	if is_zero_approx(direction):
		return

	_facing = signf(direction)
	sprite.flip_h = _facing < 0.0
	carried.flip_h = sprite.flip_h
	carried.position = Vector2(mouth.position.x * _facing, mouth.position.y + _bob())


# The head holds one height for a whole frame, so the ball steps with the frame instead of sliding.
func _bob() -> float:
	return -bob_amplitude if sprite.frame % 2 == 0 else bob_amplitude


func _reach_for_ball(ball: Ball) -> void:
	if ball.sprite == null:
		return

	_mouth_ball = ball


# The mouth shows the trip's first ball until the trip's keys are cleared on delivery.
func _take_into_mouth(ball: Ball) -> void:
	ball.hide_art()

	if ball.sprite != null and _carried_keys.is_empty():
		carried.texture = ball.sprite.texture
		carried.scale = ball.sprite.scale
		carried.texture_filter = ball.sprite.texture_filter

		carried.show()


func _drop_from_mouth() -> void:
	if is_instance_valid(_mouth_ball):
		_mouth_ball.sprite.position = Vector2.ZERO

	_mouth_ball = null

	if _carried_keys.is_empty():
		carried.hide()


# The balls' resting height is the floor the dog walks on.
func _floor_y() -> float:
	return BallTracker.get_court_ball_spawn().y


func _chase_animation() -> StringName:
	return &"run" if _carried_keys.is_empty() else &"carry_walk"


func _speed() -> float:
	var speed: float = walk_speed * (1.0 + UpgradeManager.get_bonus(UpgradeManager.DOG_SPEED_KEY))

	return speed * run_speed_scale if _errand == Errand.TO_BALL else speed


func _capacity() -> int:
	return 1 + roundi(UpgradeManager.get_bonus(UpgradeManager.DOG_CAPACITY_KEY))


func _play(animation: StringName) -> void:
	if sprite.animation != animation or not sprite.is_playing():
		sprite.play(animation)


# A ball that no longer fits, when the feeder filled during the trip, rests next to Sam.
func _deliver_carried_balls() -> void:
	for ball_key: String in _carried_keys:
		if _feeder_room() > 0:
			BallManager.load_into_feeder(ball_key)
		else:
			BallTracker.rest_next_to_sam(ball_key)

	_carried_keys.clear()

	_drop_from_mouth()


func _drop_off_position() -> Vector2:
	var feeder: Feeder = _feeder()

	if feeder != null and feeder.room() > 0:
		return feeder.global_position

	return BallTracker.get_court_ball_spawn()


func _feeder() -> Feeder:
	return placement_link.find_placed(UpgradeManager.FEEDER_KEY) as Feeder


# Without a feeder there is no room, so the dog carries to Sam.
func _feeder_room() -> int:
	var feeder: Feeder = _feeder()

	return 0 if feeder == null else feeder.room()


# A missed ball counts while it still bounces, so the dog sets off at the miss, not once it settles.
# Freeing a picked-up ball wakes those near it, so the chase also holds through that, godot#64890.
func _is_out_at_rest(ball: Ball) -> bool:
	return (
		is_instance_valid(ball)
		and not ball.is_temporary
		and BallTracker.get_balls().has(ball)
		and ball.play_state == Ball.PlayState.OUT_REST
	)


func _settle(at_rest: bool) -> void:
	if at_rest and _settled:
		return

	_settled = at_rest
	z_index = rest_z_index if at_rest else _standing_z_index

	_kill_settle()

	if at_rest:
		scale = _standing_scale * rest_scale

		return

	_rest_start_distance = 0.0

	_settle_tween = create_tween()
	_settle_tween.tween_property(self, "scale", _standing_scale, settle_time)


# The settle tween and the rest walk both write scale, so whichever takes over ends the other.
func _kill_settle() -> void:
	if _settle_tween != null and _settle_tween.is_valid():
		_settle_tween.kill()


func _go_idle() -> void:
	_target = null
	_errand = Errand.IDLE


# The head is down on the pick-up's first frame and lifts after it, so the ball rises with it.
func _on_frame_changed() -> void:
	if _errand == Errand.PICKING_UP and sprite.frame > 0 and is_instance_valid(_mouth_ball):
		_mouth_ball.sprite.global_position = carried.global_position


func _on_animation_finished() -> void:
	if _errand != Errand.PICKING_UP:
		return

	if not _is_out_at_rest(_target):
		_drop_from_mouth()
		_continue_trip()

		return

	var picked_key: String = _target.ball_key

	_take_into_mouth(_target)
	_carried_keys.append(picked_key)

	# A carried ball stays loose where it lay, so a save mid-carry keeps it.
	BallTracker.release_ball(picked_key)

	_mouth_ball = null
	_continue_trip()


func _continue_trip() -> void:
	_target = null

	if _carried_keys.is_empty():
		_go_idle()

		return

	var has_room_in_trip: bool = (
		_carried_keys.size() < FetchPlanner.trip_size(_capacity(), _feeder_room())
	)

	if has_room_in_trip and _look_for_ball():
		return

	_errand = Errand.CARRYING

	_play(&"carry_walk")
