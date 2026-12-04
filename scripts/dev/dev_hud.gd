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

var _court: Court
var _player_overlay: Node2D
var _partner_overlay: Node2D


func _ready() -> void:
	clearance_button.visible = not ProgressionManager.is_shop_unlocked()
	clearance_button.pressed.connect(_on_clearance_button_pressed)
	ProgressionManager.shop_unlocked_changed.connect(_on_shop_unlocked_changed)

	for group in [PERSPECTIVE_GUIDE_GROUP, SKETCH_REFERENCE_GROUP]:
		_on_group_toggled(false, group)

	_add_group_toggle("Perspective guide", PERSPECTIVE_GUIDE_GROUP)
	_add_group_toggle("Sketch reference", SKETCH_REFERENCE_GROUP)

	get_tree().node_added.connect(_on_node_added)

	# The main scene is already in the tree by now, so node_added never fired for its court.
	for existing_court: Court in get_tree().root.find_children("*", "Court", true, false):
		_track_court(existing_court)


func _exit_tree() -> void:
	if ProgressionManager.shop_unlocked_changed.is_connected(_on_shop_unlocked_changed):
		ProgressionManager.shop_unlocked_changed.disconnect(_on_shop_unlocked_changed)

	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)

	_release_court()


func _on_node_added(node: Node) -> void:
	if node is Court:
		_track_court(node)


func _track_court(court: Court) -> void:
	if court == _court:
		return

	_release_court()
	_court = court
	_court.tree_exiting.connect(_release_court)

	if _court.is_node_ready():
		_wire_court()
	else:
		_court.ready.connect(_wire_court, CONNECT_ONE_SHOT)


func _wire_court() -> void:
	_court.partner_changed.connect(_on_partner_changed)
	_player_overlay = _attach_overlay(_court.player_paddle)
	_on_partner_changed()


func _release_court() -> void:
	if _court == null:
		return

	if _court.tree_exiting.is_connected(_release_court):
		_court.tree_exiting.disconnect(_release_court)

	if _court.ready.is_connected(_wire_court):
		_court.ready.disconnect(_wire_court)

	if _court.partner_changed.is_connected(_on_partner_changed):
		_court.partner_changed.disconnect(_on_partner_changed)

	for overlay in [_player_overlay, _partner_overlay]:
		if is_instance_valid(overlay):
			overlay.queue_free()

	_player_overlay = null
	_partner_overlay = null
	_court = null
	_push_paddles()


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
	if is_instance_valid(_partner_overlay):
		_partner_overlay.queue_free()

	_partner_overlay = null

	if _court.partner_paddle != null:
		_partner_overlay = _attach_overlay(_court.partner_paddle)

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
	var paddles: Array[Paddle] = []

	if _court != null and _court.player_paddle != null:
		paddles.append(_court.player_paddle)

	if _court != null and _court.partner_paddle != null:
		paddles.append(_court.partner_paddle)

	if dev_bounce_overlay != null:
		dev_bounce_overlay.set_paddles(paddles)

	if player_sprite != null:
		player_sprite.set_paddles(paddles)
