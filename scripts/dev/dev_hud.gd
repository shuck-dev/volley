## Connects the dev panels and overlays to the running scene.

class_name DevHud
extends CanvasLayer

const PADDLE_DEV_OVERLAY_SCENE := "res://scenes/dev/paddle_dev_overlay.tscn"

@export_group("Panels")
## The checkboxes that draw over the game.
@export var overlays_panel: DevOverlaysPanel

## The size Sam is drawn at.
@export var sam_size_readout: SamSizeReadout

## The controls for fitting Martha's sprite to the court.
@export var martha_art_controls: MarthaArtControls

@export_group("Overlay")
## The angles a paddle can return a ball at.
@export var dev_bounce_overlay: DevBounceOverlay

## The line a ball crosses to earn soul.
@export var soul_bound_overlay: SoulBoundOverlay

var _court: Court
var _perspective_guide: PerspectiveGuide
var _reference_sketch: ReferenceSketch
var _player_overlay: DevOverlay
var _partner_overlay: DevOverlay
var _layout_overlay: LayoutOverlay


func _ready() -> void:
	overlays_panel.add_guide(
		"Perspective", "The lines the venue is drawn along", _on_perspective_guide_toggled
	)

	overlays_panel.add_guide("Sketch", "The sketch the art follows", _on_sketch_reference_toggled)

	overlays_panel.add_guide(
		"Layout outlines", "A box around each part of the interface", _on_layout_outlines_toggled
	)

	get_tree().node_added.connect(_on_node_added)

	# The main scene is already in the tree by now, so node_added never fired for its court.
	for existing_court: Court in get_tree().root.find_children("*", "Court", true, false):
		_track_court(existing_court)

	for existing_guide: PerspectiveGuide in get_tree().root.find_children(
		"*", "PerspectiveGuide", true, false
	):
		_track_guide(existing_guide)

	for existing_sketch: ReferenceSketch in get_tree().root.find_children(
		"*", "ReferenceSketch", true, false
	):
		_track_sketch(existing_sketch)


func _exit_tree() -> void:
	_release_layout_overlay()
	_release_court()


func _on_node_added(node: Node) -> void:
	var court := node as Court

	if court != null:
		_track_court(court)

	var guide := node as PerspectiveGuide

	if guide != null:
		_track_guide(guide)

	var sketch := node as ReferenceSketch

	if sketch != null:
		_track_sketch(sketch)


func _track_guide(guide: PerspectiveGuide) -> void:
	_perspective_guide = guide
	guide.tree_exiting.connect(_clear_guide.bind(guide), CONNECT_ONE_SHOT)


func _clear_guide(guide: PerspectiveGuide) -> void:
	if _perspective_guide == guide:
		_perspective_guide = null


func _track_sketch(sketch: ReferenceSketch) -> void:
	_reference_sketch = sketch
	sketch.tree_exiting.connect(_clear_sketch.bind(sketch), CONNECT_ONE_SHOT)


func _clear_sketch(sketch: ReferenceSketch) -> void:
	if _reference_sketch == sketch:
		_reference_sketch = null


func _track_court(court: Court) -> void:
	if court == _court:
		return

	_release_court()
	_court = court
	soul_bound_overlay.court = court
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

	for stale: Variant in [_player_overlay, _partner_overlay]:
		if is_instance_valid(stale):
			var overlay: DevOverlay = stale
			overlay.queue_free()

	_player_overlay = null
	_partner_overlay = null
	_court = null
	soul_bound_overlay.court = null
	martha_art_controls.set_partner(null, &"")
	_push_paddles()


func _on_perspective_guide_toggled(pressed: bool) -> void:
	if _perspective_guide != null:
		_perspective_guide.set_dev_visible(pressed)


func _on_sketch_reference_toggled(pressed: bool) -> void:
	if _reference_sketch != null:
		_reference_sketch.set_dev_visible(pressed)


func _on_layout_outlines_toggled(pressed: bool) -> void:
	_release_layout_overlay()

	if pressed:
		_layout_overlay = LayoutOverlay.attach(get_window())


func _release_layout_overlay() -> void:
	if is_instance_valid(_layout_overlay):
		_layout_overlay.detach()

	_layout_overlay = null


func _on_partner_changed() -> void:
	if is_instance_valid(_partner_overlay):
		_partner_overlay.queue_free()

	_partner_overlay = null

	if _court.partner_paddle != null:
		_partner_overlay = _attach_overlay(_court.partner_paddle)

	martha_art_controls.set_partner(_court.partner_paddle, SaveManager.partners.active_partner)
	_push_paddles()


func _attach_overlay(paddle: Paddle) -> DevOverlay:
	var overlay_scene: PackedScene = load(PADDLE_DEV_OVERLAY_SCENE)
	var overlay: DevOverlay = overlay_scene.instantiate()

	overlay.racket_collider.racket_hitbox = paddle.racket_hitbox
	overlay.ray_overlay.ground_ray = paddle.ground_ray
	overlay.state_label.sprite = paddle.sprite
	overlay.size_ghost.paddle = paddle

	paddle.add_child(overlay)

	return overlay


func _push_paddles() -> void:
	var paddles: Array[Paddle] = []
	var overlays: Array[DevOverlay] = []

	if is_instance_valid(_player_overlay):
		overlays.append(_player_overlay)

	if is_instance_valid(_partner_overlay):
		overlays.append(_partner_overlay)

	if _court != null and _court.player_paddle != null:
		paddles.append(_court.player_paddle)

	if _court != null and _court.partner_paddle != null:
		paddles.append(_court.partner_paddle)

	if dev_bounce_overlay != null:
		dev_bounce_overlay.set_paddles(paddles)

	overlays_panel.set_paddle_overlays(overlays)
	sam_size_readout.set_sam(_court.player_paddle if _court != null else null)
