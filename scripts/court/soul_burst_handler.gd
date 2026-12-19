## Releases a tier payout as a burst of soul motes and credits the soul as they land.

class_name SoulBurstHandler
extends Node

## Seconds between each mote's spawn, so the burst streams out.
const SPAWN_INTERVAL := 0.02

## Steps of the major pentatonic scale, in semitones, that landing motes climb.
const LANDING_SCALE: Array[float] = [0.0, 2.0, 4.0, 7.0, 9.0]

## Octaves the landing run climbs before it holds at the top.
const LANDING_OCTAVES := 2

## The field the burst motes fly and draw in.
@export var mote_field: SoulMoteField

@export_group("Sounds")
## Plays as a burst releases its motes.
@export var burst_sound: PitchedSound

## Plays as motes land on Sam, a step up the scale for each landing.
@export var landing_sound: PitchedSound

var _landing_step := 0


func _ready() -> void:
	mote_field.souls_landed.connect(_on_souls_landed)


## Spawns one mote per denomination, fanned out in a star pattern, streamed over time.
func release_burst(ball: Ball, payout: int) -> void:
	if ball == null:
		return

	var values: Array[int] = SoulMath.split(payout)

	if values.is_empty():
		return

	var angle_step := TAU / values.size()

	burst_sound.play_take()
	_landing_step = 0

	_spawn_mote(ball, values[0], 0.0)

	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)

	for mote_index in range(1, values.size()):
		tween.tween_interval(SPAWN_INTERVAL)
		tween.tween_callback(_spawn_mote.bind(ball, values[mote_index], angle_step * mote_index))


## The semitones the landing [param step] plays at, climbing the scale and holding at the top.
static func landing_semitones(step: int) -> float:
	var top_step := LANDING_SCALE.size() * LANDING_OCTAVES
	var held_step := mini(step, top_step)
	var octave := floori(float(held_step) / LANDING_SCALE.size())

	return LANDING_SCALE[held_step % LANDING_SCALE.size()] + 12.0 * octave


# Variant, since the ball can be freed before its tween step fires and a typed parameter rejects it.
func _spawn_mote(source: Variant, soul_value: int, angle: float) -> void:
	if not is_instance_valid(source):
		return

	var ball: Ball = source

	mote_field.release(soul_value, ball.global_position, Vector2.RIGHT.rotated(angle))


func _on_souls_landed(soul: int) -> void:
	EconomyManager.add_soul(soul)

	landing_sound.play_take(landing_semitones(_landing_step))
	_landing_step += 1
