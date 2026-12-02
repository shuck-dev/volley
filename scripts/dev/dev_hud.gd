class_name DevHud
extends CanvasLayer

const PADDLE_DEV_OVERLAY_SCENE := "res://scenes/dev/paddle_dev_overlay.tscn"
const PERSPECTIVE_GUIDE_GROUP := &"perspective_guides"
const SKETCH_REFERENCE_GROUP := &"sketch_references"

@export var clearance_button: Button
@export var dev_panel_container: PanelContainer
@export var dev_bounce_overlay: DevBounceOverlay
@export var player_sprite: PlayerSprite
@export var art_panel: VBoxContainer

var _partner_overlay: Node2D


func _ready() -> void:
	clearance_button.visible = not ProgressionManager.is_shop_unlocked()
	clearance_button.pressed.connect(_on_clearance_button_pressed)
	ProgressionManager.shop_unlocked_changed.connect(_on_shop_unlocked_changed)

	var venue: Venue = get_parent()
	venue.court.partner_changed.connect(_on_partner_changed)
	_attach_overlay(venue.court.player_paddle)
	_on_partner_changed()

	for group in [PERSPECTIVE_GUIDE_GROUP, SKETCH_REFERENCE_GROUP]:
		_on_group_toggled(false, group)

	_add_group_toggle("Perspective guide", PERSPECTIVE_GUIDE_GROUP)
	_add_group_toggle("Sketch reference", SKETCH_REFERENCE_GROUP)


func _exit_tree() -> void:
	if ProgressionManager.shop_unlocked_changed.is_connected(_on_shop_unlocked_changed):
		ProgressionManager.shop_unlocked_changed.disconnect(_on_shop_unlocked_changed)

	var venue: Venue = get_parent()

	if venue != null and venue.court.partner_changed.is_connected(_on_partner_changed):
		venue.court.partner_changed.disconnect(_on_partner_changed)


func _add_group_toggle(label: String, group: StringName) -> void:
	var checkbox := CheckBox.new()
	checkbox.text = label
	checkbox.focus_mode = Control.FOCUS_NONE
	checkbox.toggled.connect(_on_group_toggled.bind(group))
	art_panel.add_child(checkbox)


func _on_group_toggled(shown: bool, group: StringName) -> void:
	for node: Node in get_tree().get_nodes_in_group(group):
		if node is CanvasItem:
			node.visible = shown


func _on_clearance_button_pressed() -> void:
	ProgressionManager.unlock_shop()


func _on_shop_unlocked_changed(is_unlocked: bool) -> void:
	clearance_button.visible = not is_unlocked


func _on_partner_changed() -> void:
	var venue: Venue = get_parent()

	if is_instance_valid(_partner_overlay):
		_partner_overlay.queue_free()

	_partner_overlay = null

	if venue.court.partner_paddle != null:
		_partner_overlay = _attach_overlay(venue.court.partner_paddle)

	_push_paddles()


func _attach_overlay(paddle: Paddle) -> Node2D:
	var overlay: DevOverlay = load(PADDLE_DEV_OVERLAY_SCENE).instantiate()
	var racket_collider: RacketColliderOverlay = overlay.get_node("RacketColliderOverlay")
	var ray_overlay: GroundRayOverlay = overlay.get_node("GroundRayOverlay")
	var state_label: AnimationStateLabel = overlay.get_node("AnimationStateLabel")
	racket_collider.racket_hitbox = paddle.racket_hitbox
	ray_overlay.ground_ray = paddle.ground_ray
	state_label.sprite = paddle.sprite
	paddle.add_child(overlay)

	return overlay


func _push_paddles() -> void:
	var venue: Venue = get_parent()
	var paddles: Array[Paddle] = []

	if venue.court.player_paddle != null:
		paddles.append(venue.court.player_paddle)

	if venue.court.partner_paddle != null:
		paddles.append(venue.court.partner_paddle)

	if dev_bounce_overlay != null:
		dev_bounce_overlay.set_paddles(paddles)

	if player_sprite != null:
		player_sprite.set_paddles(paddles)
