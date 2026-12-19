# Sound mixing

How a sound effect gets from a recording into the game at the right level. Overlapping sounds add up, and Godot clips whatever passes 0 dB at the final output. Clipping sounds like crunch.

## Preparing an effect

- Clean up noise first, on the original recording, before cutting it.
- Cut tight to the start, because silence there plays as a delay. Fade the end to silence, so the cut does not click.
- Match the takes of one sound to the same peak, with headroom left above it. The racket takes peak at -3 dB.
- Leave the `edit/normalize` import setting off. It raises every file's peak to 0 dB and undoes the matching.
- Compare takes by peak, by loudness over the loudest 50 ms, and by ear. LUFS, the broadcast loudness unit, averages over blocks of 400 ms. A racket hit is mostly over well inside one block, so its LUFS reading mostly measures silence.

This command prints the peak (`Peak level`) and the loudest 50 ms (`RMS peak`) of a file:

```
ffmpeg -hide_banner -i hit.wav -af astats=length=0.05 -f null /dev/null
```

## Headroom for overlap

Each doubling of similar sounds adds about 3 dB. Copies that line up exactly add 6 dB, which is the worst case.

| Sounds at once | Usual rise | Worst case |
|---|---|---|
| 2 | 3 dB | 6 dB |
| 4 | 6 dB | 12 dB |
| 8 | 9 dB | 18 dB |
| 12 | 11 dB | 22 dB |

Set a sound's level so that its peak plus the usual rise stays below -1 dB. To estimate how many play at once, multiply the hits per second by the length of one hit in seconds. Then record the busiest moment from the engine and check its peak.

## Fitting a sound to play

- Set any range that follows a game value, such as ball speed, from the values play reaches. A range set from the world's limits can leave half the takes unheard.
- When a sound should feel stronger, raise its volume as well as changing the take. Takes matched to one peak differ in tone but hardly in strength.
- Give a sound that repeats all session several takes, and never play the same take twice in a row.

## The whole mix

- Measure loudness over a long stretch of play, never one sound. Sony asks for at least 30 minutes.
- Aim for -16 LUFS, within 2 either way, with peaks below -1 dB. That is a published figure for mobile games, where console games use -24. We found no published figure for desktop or web, so -16 is our choice.
- A limiter belongs last on the Master bus, to catch the rare pile-up. The mix has to hold without it. The Master bus carries Godot's hard limiter, with its ceiling at -1 dB.
- On the web, Godot hands plain WAV and Ogg sounds to the browser, which skips bus effects. A limiter there misses those sounds, so check levels in a web build too.

## Sources

- [IESD Mix Reference Levels](https://www.audiogang.org/wp-content/uploads/2015/04/IESD-Mix-Ref-Levels-v03.02.pdf): the console and mobile targets, and the -1 dB peak ceiling.
- [Interview with Sony's Garry Taylor](https://designingsound.org/2012/07/30/video-games-and-loudness-standards-interview-with-sonys-garry-taylor/): the 30 minutes of play.
- [EBU Tech 3341](https://tech.ebu.ch/docs/tech/tech3341.pdf): how LUFS is measured.
- [Godot: importing audio samples](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_audio_samples.html): the import settings, and silence at the start.
- [Godot: audio effects](https://docs.godotengine.org/en/stable/tutorials/audio/audio_effects.html): the limiter last on Master.
- [Godot: exporting for the web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html): bus effects in the browser.
