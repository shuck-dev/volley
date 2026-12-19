## Plays its take at a chosen pitch, over any play still ringing.

class_name PitchedSound
extends AudioStreamPlayer

## A time long enough ago that the first play is never held back by the gap.
const NEVER_PLAYED_MSEC := -1000000

## The recording each play uses, a single take or a randomizer of several.
@export var take: AudioStream

## Semitones either side of its pitch a varied play may land on.
@export var pitch_spread_semitones := 0.0

## Seconds after a play during which another is skipped, so a fast run stays distinct.
@export var min_gap_seconds := 0.0

var _last_play_msec := NEVER_PLAYED_MSEC


## Plays the take [param semitones] above its recorded pitch.
func play_take(semitones := 0.0) -> void:
	# A checkout without the LFS audio loads no take.
	if take == null:
		return

	var now_msec := Time.get_ticks_msec()

	if now_msec - _last_play_msec < min_gap_seconds * 1000.0:
		return

	_last_play_msec = now_msec

	var voices := get_stream_playback() as AudioStreamPlaybackPolyphonic

	# A stopped player, such as one leaving the tree, has no playback to add voices to.
	if voices == null:
		return

	voices.play_stream(take, 0.0, 0.0, _pitch_for(semitones))


## Plays the take at a random pitch within the spread, so repeats never sound identical.
func play_varied() -> void:
	play_take(randf_range(-pitch_spread_semitones, pitch_spread_semitones))


func _pitch_for(semitones: float) -> float:
	return pow(2.0, semitones / 12.0)
