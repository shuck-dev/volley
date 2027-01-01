## The debug menu's tab of checkboxes, each drawing one overlay over the game.

class_name DevOverlaysPanel
extends HBoxContainer

@export_group("Overlays")
## The lines a paddle can return a ball along.
@export var bounce_overlay: DevBounceOverlay

## The line a ball crosses to earn soul.
@export var soul_bound_overlay: SoulBoundOverlay

## The path a ball takes above the soul bound.
@export var arc_travel_overlay: ArcTravelOverlay

## Each ball's name.
@export var ball_name_overlay: BallNameOverlay

## The ring that shows whether a held ball can be dropped.
@export var ball_drop_overlay: BallDropOverlay

@export_group("Columns")
## Checkboxes for the court.
@export var court_column: VBoxContainer

## Checkboxes for the balls.
@export var balls_column: VBoxContainer

## Checkboxes for Sam and the partner.
@export var characters_column: VBoxContainer

## Checkboxes for the drawing guides.
@export var guides_column: VBoxContainer

var _paddle_overlays: Array[DevOverlay] = []
var _paddle_switches: Dictionary[CheckBox, Callable] = {}


func _ready() -> void:
	_add_court_toggles()
	_add_ball_toggles()
	_add_character_toggles()


## Sets the overlays on Sam and the partner, and draws on them whatever is already ticked.
func set_paddle_overlays(overlays: Array[DevOverlay]) -> void:
	_paddle_overlays = overlays

	for checkbox: CheckBox in _paddle_switches:
		_set_on_paddles(checkbox.button_pressed, _paddle_switches[checkbox])


## Adds a checkbox for a drawing guide and tells [param handler] when it is ticked or cleared.
func add_guide(text: String, hint: String, handler: Callable) -> void:
	_add_toggle(guides_column, text, hint, handler)


func _add_court_toggles() -> void:
	_add_toggle(
		court_column,
		"Soul bound",
		"The line a ball crosses to earn soul",
		soul_bound_overlay.set_dev_visible
	)

	_add_toggle(
		court_column,
		"Arc travel",
		"The path a ball takes above the soul bound",
		arc_travel_overlay.set_dev_visible
	)

	_add_toggle(
		court_column,
		"Bounce cone",
		"The angles a paddle can return a ball at",
		bounce_overlay.set_dev_visible
	)

	_add_toggle(
		court_column,
		"Cone at last hit",
		"Keeps the bounce cone where the last ball was hit",
		_on_cone_follow_toggled
	)


func _add_ball_toggles() -> void:
	_add_toggle(
		balls_column, "Names", "Each ball's name beside it", ball_name_overlay.set_dev_visible
	)

	_add_toggle(
		balls_column,
		"Drop ring",
		"Whether a held ball can be dropped at the pointer",
		_on_drop_ring_toggled
	)


func _add_character_toggles() -> void:
	_add_paddle_toggle(
		"Racket collider",
		"The box a ball must touch to be hit",
		func(overlay: DevOverlay, is_shown: bool) -> void:
			overlay.set_racket_collider_visible(is_shown)
	)

	_add_paddle_toggle(
		"Animation state",
		"The name of the animation playing",
		func(overlay: DevOverlay, is_shown: bool) -> void: overlay.set_state_label_visible(is_shown)
	)

	_add_paddle_toggle(
		"Ground ray",
		"The line that finds the floor",
		func(overlay: DevOverlay, is_shown: bool) -> void: overlay.set_ground_ray_visible(is_shown)
	)

	_add_paddle_toggle(
		"Size ghost",
		"A see-through copy at the earlier size",
		func(overlay: DevOverlay, is_shown: bool) -> void: overlay.set_size_ghost_visible(is_shown)
	)

	_add_toggle(
		characters_column,
		"Classic halo",
		"The oval above Sam and the glove, in place of the stitched ring",
		_on_classic_halo_toggled
	)


func _add_paddle_toggle(text: String, hint: String, switch: Callable) -> void:
	var checkbox: CheckBox = _add_toggle(
		characters_column, text, hint, _set_on_paddles.bind(switch)
	)

	_paddle_switches[checkbox] = switch


func _add_toggle(column: VBoxContainer, text: String, hint: String, handler: Callable) -> CheckBox:
	var checkbox := CheckBox.new()
	checkbox.text = text
	checkbox.tooltip_text = hint
	checkbox.focus_mode = Control.FOCUS_NONE
	checkbox.toggled.connect(handler)

	column.add_child(checkbox)

	return checkbox


func _set_on_paddles(is_shown: bool, switch: Callable) -> void:
	for overlay: DevOverlay in _paddle_overlays:
		switch.call(overlay, is_shown)


func _on_cone_follow_toggled(is_following: bool) -> void:
	bounce_overlay.follow_last_hit = is_following
	bounce_overlay.queue_redraw()


func _on_classic_halo_toggled(is_classic: bool) -> void:
	get_tree().call_group(
		HelpingHandHalo.GROUP,
		&"set_style",
		HelpingHandHalo.Style.CLASSIC if is_classic else HelpingHandHalo.Style.STITCHED
	)


func _on_drop_ring_toggled(is_shown: bool) -> void:
	ball_drop_overlay.dev_visible = is_shown
