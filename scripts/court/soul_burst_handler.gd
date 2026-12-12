class_name SoulBurstHandler
extends Node

const MOTE_SCENE: PackedScene = preload("res://scenes/effects/burst_soul_mote.tscn")

## Delay between each mote's spawn, so the burst streams out rather than popping all at once.
const SPAWN_INTERVAL := 0.02

## Catcher on the player paddle, assigned by Court once the paddle is spawned.
var player_catcher: SoulCatcher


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


# Variant, since the ball can be freed before its tween step fires and a typed parameter rejects that.
func _spawn_mote(source: Variant, soul_value: int, angle: float) -> void:
	if not is_instance_valid(source):
		return

	var ball: Ball = source

	var mote: BurstSoulMote = MOTE_SCENE.instantiate()
	mote.soul_value = soul_value
	mote.landed.connect(_on_mote_landed)

	add_child(mote)

	mote.global_position = ball.global_position
	mote.reset_physics_interpolation()
	mote.burst_toward(player_catcher, Vector2.RIGHT.rotated(angle))


func _on_mote_landed(soul_value: int) -> void:
	EconomyManager.add_soul(soul_value)
