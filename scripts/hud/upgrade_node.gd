class_name UpgradeNode
extends Control

signal hovered(upgrade_node: UpgradeNode)
signal unhovered(upgrade_node: UpgradeNode)

enum Look { OWNED, OPEN, LOCKED }

## Each swing of the shake as a share of shake_distance, ending back at rest.
const _SHAKE_SWINGS: Array[float] = [-1.0, 1.0, -0.5, 0.0]

@export var upgrade: UpgradeDefinition

## The clickable face; clicking buys the next level.
@export var face: TextureButton

@export var icon_rect: TextureRect
@export var halo: Control
@export var pips: UpgradePips

@export_group("Looks")
@export var owned_face: Texture2D
@export var open_face: Texture2D

## Shown while the next level costs more soul than the player has, owned or not.
@export var unaffordable_face: Texture2D
@export var locked_face: Texture2D
@export var lock_icon: Texture2D
@export var light_ink := Color(1.0, 0.98, 0.94)
@export var locked_ink := Color(0.71, 0.667, 0.573)

## Radius of the drawn circle as a share of the node width; matches the face art.
@export var face_radius_ratio := 0.43

@export_group("Refusal")
## How far the node swings each way when a click cannot buy.
@export var shake_distance := 6.0

## Length of the whole shake, in seconds.
@export var shake_duration := 0.24

var _rest_x_by_visual: Dictionary[Control, float] = {}
var _shake_tween: Tween


func _ready() -> void:
	for visual: Control in [halo, face, icon_rect, pips]:
		_rest_x_by_visual[visual] = visual.position.x

	UpgradeManager.upgrade_level_changed.connect(_refresh.unbind(2))
	BallManager.soul_balance_changed.connect(_refresh.unbind(1))
	ProgressionManager.partner_recruited.connect(_refresh.unbind(1))

	face.pressed.connect(_on_face_pressed)
	face.mouse_entered.connect(hovered.emit.bind(self))
	face.mouse_exited.connect(unhovered.emit.bind(self))

	_refresh()


func get_look() -> Look:
	var level := UpgradeManager.get_level(upgrade.key)

	if level > 0:
		return Look.OWNED

	if not UpgradeManager.is_unlocked(upgrade.key):
		return Look.LOCKED

	return Look.OPEN


## Centre of the face in the parent's space, where graph edges meet.
func get_centre() -> Vector2:
	return position + size / 2.0


## Radius of the drawn circle, so edges stop at its rim rather than its centre.
func get_radius() -> float:
	return size.x * face_radius_ratio


func _refresh() -> void:
	var look := get_look()
	var ink := _ink_for(look)

	face.texture_normal = unaffordable_face if _is_unaffordable() else _face_for(look)
	icon_rect.texture = lock_icon if look == Look.LOCKED else _load_icon()
	icon_rect.modulate = ink
	halo.visible = UpgradeManager.can_buy(upgrade.key)

	pips.show_levels(UpgradeManager.get_level(upgrade.key), upgrade.get_max_level(), ink)


func _is_unaffordable() -> bool:
	return (
		UpgradeManager.is_unlocked(upgrade.key)
		and not UpgradeManager.is_maxed(upgrade.key)
		and not UpgradeManager.can_buy(upgrade.key)
	)


func _load_icon() -> Texture2D:
	if upgrade.icon_path.is_empty():
		return null

	return load(upgrade.icon_path)


func _face_for(look: Look) -> Texture2D:
	match look:
		Look.OWNED:
			return owned_face

		Look.OPEN:
			return open_face

	return locked_face


func _ink_for(look: Look) -> Color:
	if look == Look.LOCKED:
		return locked_ink

	return light_ink


func _on_face_pressed() -> void:
	if not UpgradeManager.buy(upgrade.key):
		_shake()


func _shake() -> void:
	if _shake_tween != null:
		_shake_tween.kill()

	_offset_visuals(0.0)

	var step := shake_duration / _SHAKE_SWINGS.size()
	var from := 0.0

	_shake_tween = create_tween()

	for swing in _SHAKE_SWINGS:
		var to := swing * shake_distance
		_shake_tween.tween_method(_offset_visuals, from, to, step)
		from = to


func _offset_visuals(offset: float) -> void:
	for visual: Control in _rest_x_by_visual:
		visual.position.x = _rest_x_by_visual[visual] + offset
