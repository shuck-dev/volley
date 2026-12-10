## A dog that fetches balls resting on the floor into the feeder, or next to Sam without one.

class_name FetcherDog
extends Node2D

enum Errand { IDLE, TO_BALL, PICKING_UP, CARRYING }

## How small the dog draws once it settles behind the court.
const REST_SCALE: float = 0.55

## What the settled dog draws behind, which the standing dog takes back when it wakes.
const REST_Z_INDEX: int = -2

## How long the dog takes to settle down or stand back up, in seconds.
const SETTLE_TIME: float = 0.35

## What the venue hands the dog when it places it.
@export var placement_link: PlacementLink

## The dog's idle, walk, carry and pick-up animations.
@export var sprite: AnimatedSprite2D

## How fast the dog walks, in pixels per second.
@export var walk_speed: float = 220.0

## How close the dog walks to a ball or a drop-off before it stops.
@export var reach: float = 12.0

## Without a feeder, balls this close along the floor to where the dog drops them are left alone.
@export var drop_off_clearance: float = 80.0

var _errand: Errand = Errand.IDLE
var _target: Ball
var _carried_key: String = ""
var _home: Vector2
var _standing_scale: Vector2
var _standing_z_index: int
var _settled: bool = false
var _settle_tween: Tween


func _ready() -> void:
	_home = global_position
	_standing_scale = scale
	_standing_z_index = z_index

	sprite.animation_finished.connect(_on_animation_finished)
	sprite.play(&"rest")


func _physics_process(delta: float) -> void:
	match _errand:
		Errand.IDLE:
			_look_for_ball()

			if _errand == Errand.IDLE:
				_rest(delta)

		Errand.TO_BALL:
			_walk_to_ball(delta)

		Errand.CARRYING:
			_carry(delta)


## The index of the ball nearest `from_x` along the floor, or -1 when none is fetchable.
## Balls within `clearance` of `drop_off` along the floor are skipped, however high they stack.
static func nearest_fetchable(
	from_x: float, ball_positions: Array[Vector2], drop_off: Vector2, clearance: float
) -> int:
	var nearest_index: int = -1
	var nearest_distance: float = INF

	for index in ball_positions.size():
		var ball_position: Vector2 = ball_positions[index]

		if absf(ball_position.x - drop_off.x) <= clearance:
			continue

		var distance: float = absf(ball_position.x - from_x)

		if distance < nearest_distance:
			nearest_index = index
			nearest_distance = distance

	return nearest_index


func _look_for_ball() -> void:
	var resting: Array[Ball] = _resting_balls()
	var positions: Array[Vector2] = []

	for ball: Ball in resting:
		positions.append(ball.global_position)

	# With a feeder every floor ball goes in, so only the drop-off next to Sam is kept clear.
	var clearance: float = drop_off_clearance if _feeder() == null else 0.0
	var index: int = nearest_fetchable(
		global_position.x, positions, BallTracker.get_court_ball_spawn(), clearance
	)

	if index < 0:
		return

	_target = resting[index]
	_errand = Errand.TO_BALL

	_settle(false)
	sprite.play(&"walk")


# With nothing to fetch, the dog goes back to where it was placed and lies down.
func _rest(delta: float) -> void:
	var has_arrived: bool = _walk_to(_home.x, delta)

	if not has_arrived:
		sprite.play(&"walk")

		return

	sprite.play(&"rest")
	_settle(true)


func _walk_to_ball(delta: float) -> void:
	if not BallTracker.is_loose(_target):
		_go_idle()

		return

	var has_arrived: bool = _walk_to(_target.global_position.x, delta)

	if not has_arrived:
		return

	_errand = Errand.PICKING_UP

	sprite.play(&"pick_up")


func _carry(delta: float) -> void:
	var has_arrived: bool = _walk_to(_drop_off_position().x, delta)

	if not has_arrived:
		return

	_deliver_carried_ball()
	_go_idle()


func _walk_to(target_x: float, delta: float) -> bool:
	var offset: float = target_x - global_position.x

	if absf(offset) <= reach:
		return true

	sprite.flip_h = offset < 0.0
	global_position.x = move_toward(global_position.x, target_x, walk_speed * delta)

	return false


func _deliver_carried_ball() -> void:
	if _feeder() != null:
		BallManager.load_into_feeder(_carried_key)
	else:
		BallTracker.rest_next_to_sam(_carried_key)

	_carried_key = ""


func _drop_off_position() -> Vector2:
	var feeder: Node2D = _feeder()

	if feeder != null:
		return feeder.global_position

	return BallTracker.get_court_ball_spawn()


func _feeder() -> Node2D:
	return placement_link.find_placed(CatalogueManager.FEEDER_KEY)


func _resting_balls() -> Array[Ball]:
	var resting: Array[Ball] = []

	for ball: Ball in BallTracker.get_balls():
		if BallTracker.is_loose(ball):
			resting.append(ball)

	return resting


# Settles the dog small and behind the court, or stands it back up for an errand.
func _settle(at_rest: bool) -> void:
	if _settled == at_rest:
		return

	_settled = at_rest
	z_index = REST_Z_INDEX if at_rest else _standing_z_index

	if _settle_tween != null and _settle_tween.is_valid():
		_settle_tween.kill()

	_settle_tween = create_tween()
	_settle_tween.tween_property(
		self, "scale", Vector2.ONE * REST_SCALE if at_rest else _standing_scale, SETTLE_TIME
	)


func _go_idle() -> void:
	_target = null
	_errand = Errand.IDLE


# A carried ball stays loose where it lay, so a save mid-carry keeps it.
func _on_animation_finished() -> void:
	if _errand != Errand.PICKING_UP:
		return

	if not BallTracker.is_loose(_target):
		_go_idle()

		return

	_carried_key = _target.ball_key
	_target = null

	BallTracker.release_ball(_carried_key)

	_errand = Errand.CARRYING

	sprite.play(&"carry_walk")
