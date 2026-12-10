## A court machine the player loads with balls, which serves them to keep a ball in play.

class_name Feeder
extends DropTarget

## Balls the feeder keeps in play.
const BALLS_IN_PLAY: int = 1

const _LOADED_BALL_RADIUS: float = 7.0
const _LOADED_BALL_SPACING: float = 16.0
const _HOPPER_SLOTS: int = 4

## Fires each chance to serve.
@export var serve_timer: Timer

## Where a served ball leaves the feeder.
@export var serve_point: Marker2D

## Where the first loaded ball shows, with the rest stacked above it.
@export var hopper_bottom: Marker2D

## The colour a loaded ball shows in.
@export var loaded_ball_colour: Color = Color(0.93, 0.88, 0.74)


func _ready() -> void:
	super._ready()

	serve_timer.timeout.connect(serve_if_short)
	BallManager.state_changed.connect(queue_redraw, CONNECT_DEFERRED)


func _draw() -> void:
	var loaded_count: int = BallManager.get_balls_in(Placement.Location.IN_FEEDER).size()
	var shown_count: int = mini(loaded_count, _HOPPER_SLOTS)

	for index in shown_count:
		var offset := Vector2(0.0, -_LOADED_BALL_SPACING * index)

		draw_circle(hopper_bottom.position + offset, _LOADED_BALL_RADIUS, loaded_ball_colour)


func can_accept(item: HeldBall, world_position: Vector2, _screen_position: Vector2) -> bool:
	return not item.is_temporary() and contains_point(world_position)


func accept(item: HeldBall, _world_position: Vector2, _gesture_velocity: Vector2) -> bool:
	item.store()

	return BallManager.load_into_feeder(item.key)


## Serves the next loaded ball when fewer balls than BALLS_IN_PLAY are in play.
func serve_if_short() -> void:
	if BallTracker.count_balls_in_play() >= BALLS_IN_PLAY:
		return

	var loaded: Array[String] = BallManager.get_balls_in(Placement.Location.IN_FEEDER)

	if loaded.is_empty():
		return

	# Bringing the ball into play moves it onto the court, which takes it out of the hopper.
	BallTracker.bring_into_play(loaded[0], serve_point.global_position, _serve_velocity())


func _serve_velocity() -> Vector2:
	var speed: float = BallManager.get_default_ball_launch_velocity().length()

	return serve_point.global_position.direction_to(_court_centre()) * speed


func _court_centre() -> Vector2:
	# The court places the feeder as its own child, and the court's origin is its centre.
	var court := get_parent() as Node2D

	if court == null:
		return serve_point.global_position + Vector2.LEFT

	return court.global_position
