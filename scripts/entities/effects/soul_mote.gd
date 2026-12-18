@abstract class_name SoulMote
extends Area2D

## Colour for each SoulMath denomination, smallest first.
const DENOMINATION_COLOURS: Array[Color] = [
	Color(1.0, 1.0, 1.0),
	Color(0.45, 0.75, 1.0),
	Color(0.6, 0.2, 0.9),
	Color(1.0, 0.65, 0.15),
]

## How many positions the trail keeps before destroying the oldest.
const TRAIL_LENGTH := 12

## How fast the mote's heading turns toward where it is going.
@export var turn_degrees_per_second := 240.0

@export var sprite: Sprite2D
@export var glow: Sprite2D
@export var trail: Line2D

## Soul carried by the mote.
var soul_value := 0

var _heading := Vector2.RIGHT
var _previous_position := Vector2.ZERO


func _ready() -> void:
	var colour: Color = colour_for(soul_value)

	sprite.modulate = colour
	glow.modulate = colour
	trail.modulate = colour


## The colour of the largest denomination an amount of soul covers.
static func colour_for(soul: int) -> Color:
	var rung := 0
	var denomination := 1

	while denomination * SoulMath.DENOMINATION_STEP <= soul:
		denomination *= SoulMath.DENOMINATION_STEP
		rung += 1

	return DENOMINATION_COLOURS[mini(rung, DENOMINATION_COLOURS.size() - 1)]


## The heading one step on, turning to [param destination] at [param turn_rate] degrees a second.
## The turn tightens when the destination sits inside the turning circle.
static func steered_heading(
	heading: Vector2,
	origin: Vector2,
	destination: Vector2,
	delta: float,
	speed: float,
	turn_rate: float
) -> Vector2:
	var to_destination: Vector2 = destination - origin
	var target_direction: Vector2 = to_destination.normalized()

	if target_direction == Vector2.ZERO:
		return heading

	var turn_degrees: float = turn_rate
	var turning_radius: float = speed / deg_to_rad(turn_rate)
	var distance: float = to_destination.length()

	# Increase turn until target is hit, in case of orbiting.
	if distance < turning_radius:
		turn_degrees *= turning_radius / maxf(distance, 1.0)

	var max_turn_radians := deg_to_rad(turn_degrees) * delta
	var turn_radians := clampf(
		heading.angle_to(target_direction), -max_turn_radians, max_turn_radians
	)

	return heading.rotated(turn_radians)


func _physics_process(delta: float) -> void:
	_previous_position = global_position

	_fly(delta)

	_update_trail()


func _process(_delta: float) -> void:
	_move_trail_head()


@abstract func _fly(_delta: float) -> void


func _update_trail() -> void:
	trail.add_point(global_position)

	while trail.get_point_count() > TRAIL_LENGTH:
		trail.remove_point(0)


# The sprite draws between physics ticks, so the head follows it rather than the last tick.
func _move_trail_head() -> void:
	var count: int = trail.get_point_count()

	if count == 0:
		return

	var fraction: float = Engine.get_physics_interpolation_fraction()
	trail.set_point_position(count - 1, _previous_position.lerp(global_position, fraction))


func _steer_toward(destination: Vector2, delta: float, speed: float) -> void:
	_heading = steered_heading(
		_heading, global_position, destination, delta, speed, turn_degrees_per_second
	)
