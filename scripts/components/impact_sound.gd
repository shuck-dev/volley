## Plays an impact that grows harder and louder with its speed, a fresh take each time.

class_name ImpactSound
extends AudioStreamPlayer

@export_group("Takes")
## Recordings of gentle impacts, one picked for each, or none so the hard takes play at every speed.
@export var gentle_takes: AudioStreamRandomizer

## Recordings of hard impacts, one picked for each impact.
@export var hard_takes: AudioStreamRandomizer

@export_group("Speed")
## Impact speed in pixels a second up to which only a gentle take plays.
@export var gentle_up_to := 300.0

## Impact speed in pixels a second from which only a hard take plays.
@export var hard_from := 800.0

@export_group("Volume")
## Volume of the gentlest impact against the hardest, in decibels.
@export var gentlest_volume_db := -9.0


## Plays one impact at [param speed] pixels a second, over any still ringing.
func play_impact(speed: float) -> void:
	var hardness := hardness_at(speed, gentle_up_to, hard_from)
	var volumes := take_volumes(hardness, gentle_takes != null, gentlest_volume_db)

	_play_take(gentle_takes, volumes.x)
	_play_take(hard_takes, volumes.y)


## How hard an impact sounds at [param speed], from 0 for all gentle to 1 for all hard.
static func hardness_at(speed: float, all_gentle: float, all_hard: float) -> float:
	if all_hard <= all_gentle:
		return 1.0 if speed >= all_hard else 0.0

	return clampf((speed - all_gentle) / (all_hard - all_gentle), 0.0, 1.0)


## Linear volumes for the gentle and hard takes, as x and y, at [param hardness].
static func take_volumes(hardness: float, has_gentle_takes: bool, gentlest_db: float) -> Vector2:
	var volume := db_to_linear(lerpf(gentlest_db, 0.0, hardness))

	if not has_gentle_takes:
		return Vector2(0.0, volume)

	# A quarter turn keeps the two takes' combined loudness level across the blend.
	var blend_angle := hardness * PI * 0.5

	return Vector2(cos(blend_angle), sin(blend_angle)) * volume


# Each voice takes its own volume, so a new impact leaves the one still ringing as it was.
func _play_take(takes: AudioStreamRandomizer, volume: float) -> void:
	# A checkout without the LFS audio loads no takes.
	if takes == null or is_zero_approx(volume):
		return

	var voices := get_stream_playback() as AudioStreamPlaybackPolyphonic

	voices.play_stream(takes, 0.0, linear_to_db(volume))
