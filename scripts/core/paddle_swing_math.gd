class_name PaddleSwingMath
extends RefCounted


## Seconds until the ball reaches the racket hitbox, or -1.0 if effectively stationary.
static func time_to_contact(
	hitbox_position: Vector2, ball_position: Vector2, ball_velocity: Vector2
) -> float:
	if ball_velocity.length() < 1.0:
		return -1.0

	return hitbox_position.distance_to(ball_position) / ball_velocity.length()


## Seconds into the swing to open at so its contact frame lands on contact, or -1.0 while it can still wait.
static func swing_start_offset(
	time_to_contact_seconds: float, contact_frame_index: int, base_fps: float
) -> float:
	var wind_up_seconds: float = 0.0

	if base_fps > 0.0:
		wind_up_seconds = maxi(contact_frame_index, 0) / base_fps

	if time_to_contact_seconds > wind_up_seconds:
		return -1.0

	return wind_up_seconds - maxf(time_to_contact_seconds, 0.0)


## Frames played before contact for `animation`, kept within 0 to `frame_count` (the animation's end).
static func resolve_contact_frame(
	table: Dictionary[StringName, int],
	animation: StringName,
	default_frame: int,
	frame_count: int,
) -> int:
	return clampi(table.get(animation, default_frame), 0, maxi(frame_count, 0))
