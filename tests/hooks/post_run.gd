extends GutHookScript

## Lets audio finish before exit, since headless audio mixes in real time and fixed frames end the run early.

## Wall-clock time the audio thread gets to release the last sounds tests started.
const AUDIO_DRAIN_MSEC: int = 250


## Waits out the audio thread so no playing sound is still held at exit.
func run() -> void:
	OS.delay_msec(AUDIO_DRAIN_MSEC)
