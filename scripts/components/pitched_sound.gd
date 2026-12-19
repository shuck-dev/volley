## Plays its take at a chosen pitch, over any play still ringing.

class_name PitchedSound
extends AudioStreamPlayer

## The recording each play uses, a single take or a randomizer of several.
@export var take: AudioStream


## Plays the take [param semitones] above its recorded pitch.
func play_take(semitones := 0.0) -> void:
	# A checkout without the LFS audio loads no take.
	if take == null:
		return

	var voices := get_stream_playback() as AudioStreamPlaybackPolyphonic

	voices.play_stream(take, 0.0, 0.0, pitch_for(semitones))


## The playback speed that raises a take by [param semitones].
static func pitch_for(semitones: float) -> float:
	return pow(2.0, semitones / 12.0)
