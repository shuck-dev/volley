## Releases a tier payout as a burst of soul motes and credits the soul as they land.

class_name SoulBurstHandler
extends Node

## Seconds between each mote's spawn, so the burst streams out.
const SPAWN_INTERVAL := 0.02

## Semitones either side of its pitch a mote's release or landing may play at.
const MOTE_PITCH_SPREAD := 1.0

## Most landing sounds one frame plays, so a crowd of arrivals stays light.
const LANDINGS_HEARD_PER_FRAME := 3

## The field the burst motes fly and draw in.
@export var mote_field: SoulMoteField

@export_group("Sounds")
## Plays as each mote leaves the ball.
@export var release_sound: PitchedSound

## Plays as each mote lands on Sam.
@export var landing_sound: PitchedSound

## Plays as each mote sets off, carrying it through its flight.
@export var flight_sound: PitchedSound


func _ready() -> void:
	mote_field.souls_landed.connect(_on_souls_landed)
	mote_field.motes_landed.connect(_on_motes_landed)


## Spawns one mote per denomination, fanned out in a star pattern, streamed over time.
func release_burst(ball: Ball, payout: int) -> void:
	if ball == null:
		return

	var values: Array[int] = SoulMath.split(payout)

	if values.is_empty():
		return

	var angle_step := TAU / values.size()

	_spawn_mote(ball, values[0], 0.0)

	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)

	for mote_index in range(1, values.size()):
		tween.tween_interval(SPAWN_INTERVAL)
		tween.tween_callback(_spawn_mote.bind(ball, values[mote_index], angle_step * mote_index))


# Variant, since the ball can be freed before its tween step fires and a typed parameter rejects it.
func _spawn_mote(source: Variant, soul_value: int, angle: float) -> void:
	if not is_instance_valid(source):
		return

	var ball: Ball = source

	mote_field.release(soul_value, ball.global_position, Vector2.RIGHT.rotated(angle))
	release_sound.play_take(randf_range(-MOTE_PITCH_SPREAD, MOTE_PITCH_SPREAD))
	flight_sound.play_take(randf_range(-MOTE_PITCH_SPREAD, MOTE_PITCH_SPREAD))


func _on_souls_landed(soul: int) -> void:
	EconomyManager.add_soul(soul)


func _on_motes_landed(count: int) -> void:
	for _landing in mini(count, LANDINGS_HEARD_PER_FRAME):
		landing_sound.play_take(randf_range(-MOTE_PITCH_SPREAD, MOTE_PITCH_SPREAD))
