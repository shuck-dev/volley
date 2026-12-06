class_name PaddleSwingMath
extends RefCounted


## Seconds until the ball reaches the racket hitbox, or -1.0 if effectively stationary.
static func time_to_contact(
	hitbox_position: Vector2, ball_position: Vector2, ball_velocity: Vector2
) -> float:
	if ball_velocity.length() < 1.0:
		return -1.0

	return hitbox_position.distance_to(ball_position) / ball_velocity.length()


## Speed for a swing starting now so its contact frame meets the ball, or -1.0 to wait or leave it to contact.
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


## Frames played before contact for `animation`, kept within 0 to `frame_count` (the animation's end).
static func resolve_contact_frame(
	table: Dictionary[StringName, int],
	animation: StringName,
	default_frame: int,
	frame_count: int,
) -> int:
	var frame: int = table.get(animation, default_frame)

	return clampi(frame, 0, maxi(frame_count, 0))
