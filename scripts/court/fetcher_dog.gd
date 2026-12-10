## A dog that fetches balls resting on the floor into the feeder, or next to Sam without one.

class_name FetcherDog
extends Node2D

enum Errand { IDLE, TO_BALL, PICKING_UP, CARRYING }

const CATALOGUE_KEY: StringName = &"dog"

## What the venue hands the dog when it places it.
@export var placement_link: PlacementLink

## The dog's idle, walk, carry and pick-up animations.
@export var sprite: AnimatedSprite2D

## How fast the dog walks, in pixels per second.
@export var walk_speed: float = 220.0

## How close the dog walks to a ball or a drop-off before it stops.
@export var reach: float = 12.0

## Without a feeder, balls this close to where the dog drops them are left alone.
@export var drop_off_clearance: float = 80.0

var _errand: Errand = Errand.IDLE
var _target: Ball
var _carried_key: String = ""


func _ready() -> void:
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.play(&"idle")


func _physics_process(delta: float) -> void:
	match _errand:
		Errand.IDLE:
			_look_for_ball()

		Errand.TO_BALL:
			_walk_to_ball(delta)

		Errand.CARRYING:
			_carry(delta)


## The index of the ball nearest `from_x` along the floor, or -1 when none is fetchable.
## Balls within `clearance` of `drop_off` are skipped.
static func nearest_fetchable(
	from_x: float, ball_positions: Array[Vector2], drop_off: Vector2, clearance: float
) -> int:
	var nearest_index: int = -1
	var nearest_distance: float = INF

	for index in ball_positions.size():
		var ball_position: Vector2 = ball_positions[index]

		if ball_position.distance_to(drop_off) <= clearance:
			continue

		var distance: float = absf(ball_position.x - from_x)

		if distance < nearest_distance:
			nearest_index = index
			nearest_distance = distance

	return nearest_index


func _look_for_ball() -> void:
	var resting: Array[Ball] = _resting_balls()
	var positions: Array[Vector2] = []

	for ball in resting:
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

	sprite.play(&"walk")


func _walk_to_ball(delta: float) -> void:
	if not _is_target_resting():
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

	_drop_off()
	_go_idle()


func _walk_to(target_x: float, delta: float) -> bool:
	var offset: float = target_x - global_position.x

	if absf(offset) <= reach:
		return true

	sprite.flip_h = offset < 0.0
	global_position.x = move_toward(global_position.x, target_x, walk_speed * delta)

	return false


func _drop_off() -> void:
	if _feeder() != null:
		BallManager.load_into_feeder(_carried_key)
	else:
		var drop_off: Vector2 = BallTracker.get_court_ball_spawn()

		BallTracker.release_into_rest(_carried_key, drop_off, Vector2.ZERO)
		BallManager.mark_loose_in_venue(_carried_key, drop_off)

	_carried_key = ""


func _drop_off_position() -> Vector2:
	var feeder: Node2D = _feeder()

	if feeder != null:
		return feeder.global_position

	return BallTracker.get_court_ball_spawn()


func _feeder() -> Node2D:
	if placement_link.placer == null:
		return null

	return placement_link.placer.find_placed(Feeder.CATALOGUE_KEY)


func _resting_balls() -> Array[Ball]:
	var resting: Array[Ball] = []

	for ball: Ball in BallTracker.get_balls():
		if ball.play_state == Ball.PlayState.OUT_REST and not ball.is_temporary:
			resting.append(ball)

	return resting


func _is_target_resting() -> bool:
	return is_instance_valid(_target) and _target.play_state == Ball.PlayState.OUT_REST


func _go_idle() -> void:
	_target = null
	_errand = Errand.IDLE

	sprite.play(&"idle")


# The ball leaves the floor only once the head is down, and stays loose where it lay while carried.
func _on_animation_finished() -> void:
	if _errand != Errand.PICKING_UP:
		return

	if not _is_target_resting():
		_go_idle()

		return

	_carried_key = _target.ball_key
	_target = null

	BallTracker.release_ball(_carried_key)

	_errand = Errand.CARRYING

	sprite.play(&"carry_walk")
