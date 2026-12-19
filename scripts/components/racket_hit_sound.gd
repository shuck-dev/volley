## Plays a racket hit that grows harder and louder with ball speed, a fresh take each time.

class_name RacketHitSound
extends AudioStreamPlayer

@export_group("Takes")
## Recordings of gentle hits, one picked for each hit.
@export var gentle_takes: AudioStreamRandomizer

## Recordings of hard hits, one picked for each hit.
@export var hard_takes: AudioStreamRandomizer

@export_group("Speed")
## Ball speed in pixels a second up to which only a gentle take plays.
@export var gentle_up_to := 300.0

## Ball speed in pixels a second from which only a hard take plays.
@export var hard_from := 800.0

@export_group("Volume")
## Volume of the gentlest hit against the hardest, in decibels.
@export var gentlest_volume_db := -9.0


## Plays one hit for a ball arriving at [param ball_speed] pixels a second, over any still ringing.
func play_hit(ball_speed: float) -> void:
	var hardness := hardness_at(ball_speed, gentle_up_to, hard_from)

	# A quarter turn keeps the two takes' combined loudness level across the blend.
	var blend_angle := hardness * PI * 0.5

	var volume := db_to_linear(lerpf(gentlest_volume_db, 0.0, hardness))

	_play_take(gentle_takes, cos(blend_angle) * volume)
	_play_take(hard_takes, sin(blend_angle) * volume)


## How hard a hit sounds at [param ball_speed], from 0 for all gentle to 1 for all hard.
static func hardness_at(ball_speed: float, all_gentle: float, all_hard: float) -> float:
	if all_hard <= all_gentle:
		return 1.0 if ball_speed >= all_hard else 0.0

	return clampf((ball_speed - all_gentle) / (all_hard - all_gentle), 0.0, 1.0)


# Each voice takes its own volume, so a new hit leaves the one still ringing as it was.
func _play_take(takes: AudioStreamRandomizer, volume: float) -> void:
	# A checkout without the LFS audio loads no takes.
	if takes == null or is_zero_approx(volume):
		return

	var voices := get_stream_playback() as AudioStreamPlaybackPolyphonic

	voices.play_stream(takes, 0.0, linear_to_db(volume))
