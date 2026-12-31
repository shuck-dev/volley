## One upgrade on the board, with its face, icon and level pips.

class_name UpgradeNode
extends Control

signal hovered(upgrade_node: UpgradeNode)
signal unhovered(upgrade_node: UpgradeNode)

enum Look { OWNED, OPEN, LOCKED }

# Each swing of the shake as a share of shake_distance, ending back at rest.
const _SHAKE_SWINGS: Array[float] = [-1.0, 1.0, -0.5, 0.0]

## The upgrade this node sells.
@export var upgrade: UpgradeDefinition

## The node's clickable face.
@export var face: TextureButton

## Shows the upgrade's icon, or the lock.
@export var icon_rect: TextureRect

## Shows while the next level can be bought.
@export var halo: Control

## One dot per level, filled for each level owned.
@export var pips: UpgradePips

@export_group("Face")
## The face for an owned upgrade that is maxed or affordable.
@export var owned_face: Texture2D

## The face for an unlocked, unbought upgrade the player can afford.
@export var open_face: Texture2D

## The face for a level the player cannot afford.
@export var unaffordable_face: Texture2D

## The face for a locked upgrade.
@export var locked_face: Texture2D

## Radius of the drawn circle as a share of the node width.
@export var face_radius_ratio := 0.43

@export_group("Ink")
## Icon and pip colour on an unlocked node.
@export var light_ink := Color(1.0, 0.98, 0.94)

## Icon and pip colour on a locked node.
@export var locked_ink := Color(0.71, 0.667, 0.573)

@export_group("Lock")
## The icon a locked node shows.
@export var lock_icon: Texture2D

@export_group("Refusal")
## How far the node swings each way.
@export var shake_distance := 6.0

## Length of the whole shake, in seconds.
@export var shake_duration := 0.24

var _shake_tween: Tween
var _is_tapped: bool = false


func _ready() -> void:
	# Visual-only offsets leave the face's click area where it rests.
	for visual in _visuals():
		visual.offset_transform_enabled = true

	UpgradeManager.upgrade_level_changed.connect(_refresh.unbind(2))
	UpgradeManager.upgrade_revealed.connect(_refresh.unbind(1))
	EconomyManager.soul_balance_changed.connect(_refresh.unbind(1))

	face.pressed.connect(_on_face_pressed)
	face.mouse_entered.connect(hovered.emit.bind(self))
	face.mouse_exited.connect(_on_face_exited)

	_refresh()


## Returns [constant OWNED] once bought, [constant LOCKED] until unlocked, else [constant OPEN].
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


## Radius of the drawn circle, so edges stop at its rim.
func get_radius() -> float:
	return size.x * face_radius_ratio


func _refresh() -> void:
	var look := get_look()
	var ink := _ink_for(look)

	visible = UpgradeManager.is_revealed(upgrade.key)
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
	var icon_uid := upgrade.get_icon_uid_at(UpgradeManager.get_level(upgrade.key))

	if icon_uid.is_empty():
		return null

	return load(icon_uid)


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


func _on_face_exited() -> void:
	_is_tapped = false

	unhovered.emit(self)


func _on_face_pressed() -> void:
	# A second touch presses without hovering, so no exit would ever clear its first tap.
	if PointerTracker.is_touch() and not face.is_hovered():
		return

	# Touch cannot hover before it presses, so the first tap only shows the card.
	if PointerTracker.is_touch() and not _is_tapped:
		_is_tapped = true

		hovered.emit(self)

		return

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


func _visuals() -> Array[Control]:
	return [halo, face, icon_rect, pips]


func _offset_visuals(offset: float) -> void:
	for visual in _visuals():
		visual.offset_transform_position = Vector2(offset, 0.0)
