class_name PaddleSwingMath
extends RefCounted


## Seconds until the ball reaches the racket hitbox, or -1.0 if effectively stationary.
static func time_to_contact(
	hitbox_position: Vector2, ball_position: Vector2, ball_velocity: Vector2
) -> float:
	if ball_velocity.length() < 1.0:
		return -1.0

	return hitbox_position.distance_to(ball_position) / ball_velocity.length()


## Playback speed so the contact frame lands on `time_to_contact`, never slower than normal nor past `max_speed_scale`.
static func speed_scale_for_contact_time(
	time_to_contact_seconds: float,
	contact_frame_index: int,
	base_fps: float,
	max_speed_scale: float,
) -> float:
	# Contact at boundary 0 is now, so play as fast as allowed.
	if time_to_contact_seconds <= 0.0 or base_fps <= 0.0 or contact_frame_index <= 0:
		return max_speed_scale

	var natural_seconds: float = contact_frame_index / base_fps

	return clampf(natural_seconds / time_to_contact_seconds, 1.0, max_speed_scale)


## Whether the wind-up to the contact frame can play out before contact within `max_speed_scale`.
static func wind_up_fits(
	time_to_contact_seconds: float,
	contact_frame_index: int,
	base_fps: float,
	max_speed_scale: float,
) -> bool:
	if contact_frame_index <= 0:
		return true

	if time_to_contact_seconds <= 0.0 or base_fps <= 0.0:
		return false

	return contact_frame_index / base_fps <= time_to_contact_seconds * max_speed_scale


## Whether contact is still more than one normal-speed wind-up away, so the swing can wait.
static func can_wait_for_wind_up(
	time_to_contact_seconds: float, contact_frame_index: int, base_fps: float
) -> bool:
	if base_fps <= 0.0:
		return time_to_contact_seconds > 0.0

	return time_to_contact_seconds > maxi(contact_frame_index, 0) / base_fps


## Frames played before contact for `animation`, kept within 0 to `frame_count` (the animation's end).
static func resolve_contact_frame(
	table: Dictionary[StringName, int],
	animation: StringName,
	default_frame: int,
	frame_count: int,
) -> int:
	return clampi(table.get(animation, default_frame), 0, maxi(frame_count, 0))
