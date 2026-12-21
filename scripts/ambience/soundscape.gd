## Plays a venue's [SoundscapeDefinition] as positional 2D audio and fades between definitions.

class_name Soundscape
extends Node2D

## Bus every voice plays on.
const BUS := &"Ambience"

## Volume in decibels a voice starts and ends a fade at, quiet enough to be silent.
const SILENT_DB := -60.0

## The definition the venue opens with.
@export var definition: SoundscapeDefinition

## Seconds each voice takes to fade in or out.
@export var fade_seconds := 2.0

var _voices: Array[AudioStreamPlayer2D] = []
var _voice_fades: Dictionary = {}
var _pool_timers: Array[Timer] = []
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	apply_definition(definition)


## Fades the current definition out and [param new_definition] in over [member fade_seconds].
func apply_definition(new_definition: SoundscapeDefinition) -> void:
	_fade_out_voices()
	_clear_pool_timers()

	if new_definition == null:
		return

	for layer in new_definition.loop_layers:
		_start_layer(layer)

	for pool in new_definition.one_off_pools:
		_start_pool(pool)


func _start_layer(layer: SoundscapeLoopLayer) -> void:
	var stream := _load_stream(layer.stream_uid)

	if stream == null:
		return

	var voice := _spawn_voice(stream, layer.point, SILENT_DB)
	voice.play()
	_fade_voice(voice, layer.volume_db)


func _start_pool(pool: SoundscapeOneOffPool) -> void:
	if pool.take_uids.is_empty():
		return

	var timer := Timer.new()
	timer.one_shot = true
	timer.timeout.connect(_on_pool_timeout.bind(pool, timer))

	add_child(timer)

	timer.start(pool.gap_seconds(_random.randf()))

	_pool_timers.append(timer)


func _on_pool_timeout(pool: SoundscapeOneOffPool, timer: Timer) -> void:
	_play_pool_take(pool)
	timer.start(pool.gap_seconds(_random.randf()))


func _play_pool_take(pool: SoundscapeOneOffPool) -> void:
	var take_uid: String = pool.take_uids[_random.randi_range(0, pool.take_uids.size() - 1)]
	var stream := _load_stream(take_uid)

	if stream == null:
		return

	var voice := _spawn_voice(stream, pool.point_at(Vector2(_random.randf(), _random.randf())), 0.0)
	voice.finished.connect(_on_voice_finished.bind(voice))
	voice.play()


func _spawn_voice(
	stream: AudioStream, voice_position: Vector2, volume_db: float
) -> AudioStreamPlayer2D:
	var voice := AudioStreamPlayer2D.new()
	voice.bus = BUS
	voice.stream = stream
	voice.position = voice_position
	voice.volume_db = volume_db

	add_child(voice)

	_voices.append(voice)

	return voice


func _load_stream(uid: String) -> AudioStream:
	if uid.is_empty():
		return null

	return load(uid) as AudioStream


func _fade_voice(voice: AudioStreamPlayer2D, target_db: float, free_at_end := false) -> void:
	_kill_fade(voice)

	var tween := voice.create_tween()
	tween.tween_property(voice, ^"volume_db", target_db, fade_seconds)

	if free_at_end:
		tween.tween_callback(_on_fade_out_finished.bind(voice))

	_voice_fades[voice] = tween


func _kill_fade(voice: AudioStreamPlayer2D) -> void:
	var tween: Tween = _voice_fades.get(voice)

	if tween != null:
		tween.kill()

	_voice_fades.erase(voice)


func _on_fade_out_finished(voice: AudioStreamPlayer2D) -> void:
	_voice_fades.erase(voice)
	voice.queue_free()


func _on_voice_finished(voice: AudioStreamPlayer2D) -> void:
	_voices.erase(voice)
	_kill_fade(voice)
	voice.queue_free()


func _fade_out_voices() -> void:
	for voice in _voices:
		_fade_voice(voice, SILENT_DB, true)

	_voices.clear()


func _clear_pool_timers() -> void:
	for timer in _pool_timers:
		timer.stop()
		timer.queue_free()

	_pool_timers.clear()
