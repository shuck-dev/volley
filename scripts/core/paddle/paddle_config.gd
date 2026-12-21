class_name PaddleConfig
extends Resource

## Maximum paddle travel speed in pixels per second.
@export var paddle_speed := 560.0

@export_group("Bounce")
## Maximum return-angle magnitude (degrees off horizontal) when the ball strikes the paddle edge.
@export_range(0.0, 90.0) var paddle_return_angle_max_degrees := 0.0

## Scales paddle vertical velocity into a bounce-angle bias (radians per pixel/sec).
@export_range(0.0, 0.05) var paddle_english_coefficient := 0.0

## Dead-zone floor (degrees off horizontal), so bounces keep at least this angle off horizontal.
@export_range(0.0, 30.0) var paddle_bounce_min_angle_degrees := 12.0

## Ceiling (degrees off horizontal), so bounces keep at most this angle off horizontal.
@export_range(0.0, 90.0) var paddle_bounce_max_angle_degrees := 87.0

@export_group("Swing")
## Frames played before contact, 0 to the frame count, by swing animation name.
@export var swing_contact_frames: Dictionary[StringName, int] = {}

## Frames played before contact for a swing animation with no entry in the table.
@export var swing_default_contact_frame: int = 1

@export_group("Animation")
## Vertical movement per physics frame, in pixels, below which the flying animation sees no motion.
@export var flying_motion_threshold := 1.0

## Physics frames the flying animation holds its direction once movement drops below the threshold.
@export var flying_hold_frames: int = 6

@export_group("Free Hit")
## Speed a swing gives a ball out of play, in pixels per second, added to its own motion.
@export var free_hit_swing_speed := 1200.0
