## The maths that times a swing to meet the ball.

class_name PaddleSwingMath
extends RefCounted


## Seconds until the ball reaches the racket hitbox at its closing speed, or -1.0 if not closing.
static func time_to_contact(
	hitbox_position: Vector2, ball_position: Vector2, ball_velocity: Vector2
) -> float:
	var to_hitbox: Vector2 = hitbox_position - ball_position
	var closing_speed: float = ball_velocity.dot(to_hitbox.normalized())

	if closing_speed < 1.0:
		return -1.0

	return to_hitbox.length() / closing_speed


## Speed for a swing starting now to meet the ball, or -1.0 to wait or leave it to contact.
static func anticipated_speed_scale(
	time_to_contact_seconds: float,
	contact_frame_index: int,
	base_fps: float,
	max_speed_scale: float,
) -> float:
	if time_to_contact_seconds <= 0.0 or base_fps <= 0.0 or contact_frame_index <= 0:
		return -1.0

	var wind_up_seconds: float = contact_frame_index / base_fps
	var speed_scale: float = wind_up_seconds / time_to_contact_seconds

	# Below normal speed the ball is still more than a wind-up away, so the swing waits.
	if speed_scale < 1.0 or speed_scale > max_speed_scale:
		return -1.0

	return speed_scale


## Frames before contact for [param animation], kept from 0 to its last frame, [param frame_count].
static func resolve_contact_frame(
	table: Dictionary[StringName, int],
	animation: StringName,
	default_frame: int,
	frame_count: int,
) -> int:
	var frame: int = table.get(animation, default_frame)

	return clampi(frame, 0, maxi(frame_count, 0))
