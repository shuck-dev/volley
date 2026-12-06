class_name SoulMote
extends Area2D

## Color per SoulMath denomination, smallest first.
const DENOMINATION_COLORS: Array[Color] = [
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
	var color: Color = color_for(soul_value)

	sprite.modulate = color
	glow.modulate = color
	trail.modulate = color


## The colour of the largest denomination an amount of soul covers.
static func color_for(soul: int) -> Color:
	var rung := 0
	var denomination := 1

	while denomination * SoulMath.DENOMINATION_STEP <= soul:
		denomination *= SoulMath.DENOMINATION_STEP
		rung += 1

	return DENOMINATION_COLORS[mini(rung, DENOMINATION_COLORS.size() - 1)]


func _physics_process(delta: float) -> void:
	_previous_position = global_position

	_fly(delta)

	_update_trail()


func _process(_delta: float) -> void:
	_move_trail_head()


## Moves the mote for this frame.
func _fly(_delta: float) -> void:
	assert(false, "SoulMote._fly() must be overridden by subclass")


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


## Turns the heading toward `destination`, capped by a turn rate that lifts up close.
func _steer_toward(destination: Vector2, delta: float, speed: float) -> void:
	var to_destination: Vector2 = destination - global_position
	var target_direction: Vector2 = to_destination.normalized()

	if target_direction == Vector2.ZERO:
		return

	var turn_degrees: float = turn_degrees_per_second
	var turning_radius: float = speed / deg_to_rad(turn_degrees_per_second)
	var distance: float = to_destination.length()

	# Increase turn until target is hit, in case of orbiting.
	if distance < turning_radius:
		turn_degrees *= turning_radius / maxf(distance, 1.0)

	var max_turn_radians := deg_to_rad(turn_degrees) * delta
	var turn_radians := clampf(
		_heading.angle_to(target_direction), -max_turn_radians, max_turn_radians
	)

	_heading = _heading.rotated(turn_radians)
