## The tween-driven effects (ball shake, paddle hover bob, upgrade refusal shake) settle back to rest.

extends GutTest

const UpgradeNodeScene: PackedScene = preload("res://scenes/hud/upgrade_node.tscn")
const FRAME_STEP: float = 1.0 / 60.0

var _previous_economy: EconomyState
var _previous_upgrades: UpgradesState


func before_each() -> void:
	_previous_economy = SaveManager.economy
	_previous_upgrades = SaveManager.upgrades
	SaveManager.economy = EconomyState.new()
	SaveManager.upgrades = UpgradesState.new()


func after_each() -> void:
	SaveManager.economy = _previous_economy
	SaveManager.upgrades = _previous_upgrades


func test_ball_shake_jitters_then_rests_at_zero_after_its_duration() -> void:
	var shake := _make_ball_shake()

	shake.shake()
	_advance(shake.duration / 2.0)

	assert_ne(shake.sprite.position, Vector2.ZERO, "mid-shake")
	assert_lte(shake.sprite.position.length(), shake.amplitude * sqrt(2.0))

	_advance(shake.duration)

	assert_eq(shake.sprite.position, Vector2.ZERO, "after the duration")


func test_ball_shake_retriggered_mid_shake_still_rests_at_zero() -> void:
	var shake := _make_ball_shake()

	shake.shake()
	_advance(shake.duration * 0.8)
	shake.shake()
	_advance(shake.duration * 0.5)

	assert_ne(shake.sprite.position, Vector2.ZERO, "the restarted shake is still running")

	_advance(shake.duration)

	assert_eq(shake.sprite.position, Vector2.ZERO)


func test_hover_bob_moves_sprite_within_amplitude_while_ready_flying() -> void:
	var bob := _make_hover_bob(&"ready_flying")

	_advance(_bob_cycle(bob) * 0.25)

	assert_almost_eq(bob.sprite.position.y, bob.amplitude, 0.01, "a quarter cycle up")

	_advance(_bob_cycle(bob) * 0.5)

	assert_almost_eq(bob.sprite.position.y, -bob.amplitude, 0.01, "three quarters through")


func test_hover_bob_keeps_looping_past_one_cycle() -> void:
	var bob := _make_hover_bob(&"ready_flying")

	_advance(_bob_cycle(bob) * 1.25)

	assert_almost_eq(bob.sprite.position.y, bob.amplitude, 0.01)


func test_hover_bob_leaving_ready_flying_stops_and_resets_to_zero() -> void:
	var bob := _make_hover_bob(&"ready_flying")
	_advance(_bob_cycle(bob) * 0.25)

	bob.sprite.animation = &"idle"
	_advance(1.0)

	assert_eq(bob.sprite.position.y, 0.0)


func test_hover_bob_on_another_animation_never_moves_the_sprite() -> void:
	var bob := _make_hover_bob(&"idle")

	_advance(1.0)

	assert_eq(bob.sprite.position.y, 0.0)


func test_hover_bob_resumes_when_ready_flying_returns() -> void:
	var bob := _make_hover_bob(&"idle")

	bob.sprite.animation = &"ready_flying"
	_advance(_bob_cycle(bob) * 0.25)

	assert_almost_eq(bob.sprite.position.y, bob.amplitude, 0.01)


func test_refused_click_offsets_visuals_but_never_moves_the_node() -> void:
	var upgrade_node := _make_refusing_upgrade_node()
	var rest_position := upgrade_node.position
	var rest_centre := upgrade_node.get_centre()
	var rest_face_position := upgrade_node.face.position

	upgrade_node.face.pressed.emit()

	_advance(upgrade_node.shake_duration * 0.125)

	assert_ne(upgrade_node.face.offset_transform_position, Vector2.ZERO, "face is offset")
	assert_eq(
		upgrade_node.halo.offset_transform_position, upgrade_node.face.offset_transform_position
	)
	assert_eq(
		upgrade_node.icon_rect.offset_transform_position,
		upgrade_node.face.offset_transform_position
	)
	assert_eq(
		upgrade_node.pips.offset_transform_position, upgrade_node.face.offset_transform_position
	)
	assert_eq(upgrade_node.position, rest_position)
	assert_eq(upgrade_node.get_centre(), rest_centre)
	assert_eq(upgrade_node.face.position, rest_face_position, "click area stays put")


func test_refused_click_returns_every_visual_to_rest_when_the_shake_ends() -> void:
	var upgrade_node := _make_refusing_upgrade_node()
	var rest_position := upgrade_node.position

	upgrade_node.face.pressed.emit()

	_advance(upgrade_node.shake_duration * 2.0)

	for visual: Control in [
		upgrade_node.halo, upgrade_node.face, upgrade_node.icon_rect, upgrade_node.pips
	]:
		assert_eq(visual.offset_transform_position, Vector2.ZERO, str(visual.name))

	assert_eq(upgrade_node.position, rest_position)


func test_refused_click_retriggered_mid_shake_still_returns_to_rest() -> void:
	var upgrade_node := _make_refusing_upgrade_node()

	upgrade_node.face.pressed.emit()

	_advance(upgrade_node.shake_duration * 0.4)

	upgrade_node.face.pressed.emit()

	_advance(upgrade_node.shake_duration * 2.0)

	assert_eq(upgrade_node.face.offset_transform_position, Vector2.ZERO)


func _make_ball_shake() -> BallShake:
	var shake := BallShake.new()
	shake.sprite = Sprite2D.new()

	shake.add_child(shake.sprite)

	add_child_autofree(shake)

	return shake


func _make_hover_bob(animation_name: StringName) -> HoverBob:
	var frames := SpriteFrames.new()
	frames.add_animation(&"ready_flying")
	frames.add_animation(&"idle")

	var bob := HoverBob.new()
	bob.sprite = AnimatedSprite2D.new()
	bob.sprite.sprite_frames = frames
	bob.sprite.animation = animation_name

	bob.add_child(bob.sprite)

	add_child_autofree(bob)

	return bob


func _make_refusing_upgrade_node() -> UpgradeNode:
	var upgrade_node: UpgradeNode = UpgradeNodeScene.instantiate()
	upgrade_node.upgrade = UpgradeManager.definitions[&"movement_speed"]
	upgrade_node.position = Vector2(120.0, 40.0)
	add_child_autofree(upgrade_node)

	return upgrade_node


func _bob_cycle(bob: HoverBob) -> float:
	return TAU / bob.frequency


## Steps every running tween by game time, so the effects advance without waiting on frames.
func _advance(seconds: float) -> void:
	var remaining := seconds

	while remaining > 0.0:
		var step := minf(FRAME_STEP, remaining)

		for tween in get_tree().get_processed_tweens():
			tween.custom_step(step)

		remaining -= step
