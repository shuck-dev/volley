## The cog in the top-right corner and the settings bubble that pops out of it on hover or click.

class_name SettingsMenu
extends Control

@export var cog_button: TextureButton

## The cog's drop shadow, which turns with the cog but stays below it.
@export var cog_shadow: Control

## The panel the cog shows and hides.
@export var panel: Control

@export_group("Tail")
## The speech-bubble tail, placed at the panel's top-right corner to point up at the cog.
@export var tail: Node2D

## The outline of the tail.
@export var tail_border: Polygon2D

## The inside of the tail, coloured like the panel.
@export var tail_fill: Polygon2D

@export_group("Cog")
## Degrees the cog turns each time it opens or closes the panel.
@export var cog_turn_degrees := 90.0

## Seconds a turn takes.
@export var cog_turn_seconds := 0.35

## Degrees the cog leans while the mouse is over it.
@export var cog_hover_degrees := 15.0

## Seconds the lean takes.
@export var cog_lean_seconds := 0.18

@export_group("Panel")
## Scale the panel grows from as it pops open, and shrinks to as it closes.
@export var panel_closed_scale := 0.85

## Seconds the panel takes to pop open.
@export var open_seconds := 0.22

## Seconds the panel takes to fade in as it pops open.
@export var open_fade_seconds := 0.13

## Seconds the panel takes to close.
@export var close_seconds := 0.14

## Seconds a hover-opened panel stays up after the mouse leaves the cog and the panel.
@export var hover_close_delay := 0.35

var _open := false
var _pinned := false
var _cog_rest_degrees := 0.0
var _cog_tween: Tween
var _panel_tween: Tween
var _hover_close_tween: Tween


func _ready() -> void:
	panel.visible = false

	cog_button.pressed.connect(_on_cog_pressed)
	cog_button.mouse_entered.connect(_on_cog_mouse_entered)
	cog_button.mouse_exited.connect(_on_pointer_left)
	panel.mouse_entered.connect(_cancel_hover_close)
	panel.mouse_exited.connect(_on_pointer_left)
	cog_button.resized.connect(_pivot_cog_at_centre)
	panel.resized.connect(_anchor_bubble_to_cog_corner)

	_pivot_cog_at_centre()
	_anchor_bubble_to_cog_corner()
	_colour_tail_like_panel()


func _unhandled_input(event: InputEvent) -> void:
	if _open and event.is_action_pressed(&"ui_cancel"):
		_set_open(false)
		get_viewport().set_input_as_handled()


## Opens the panel pinned when it is closed and closes it when it is open.
func toggle() -> void:
	var opening := not _open

	_set_open(opening)
	_pinned = opening


func _on_cog_pressed() -> void:
	# A click on a hover-opened panel pins it, so it stays once the mouse leaves.
	if _open and not _pinned:
		_pinned = true

		return

	toggle()


func _on_cog_mouse_entered() -> void:
	_cancel_hover_close()

	if not _open:
		_set_open(true)
	else:
		_lean_cog(cog_hover_degrees)


func _on_pointer_left() -> void:
	if not cog_button.is_hovered():
		_lean_cog(0.0)

	if _open and not _pinned:
		_schedule_hover_close()


func _schedule_hover_close() -> void:
	_cancel_hover_close()

	_hover_close_tween = create_tween()
	_hover_close_tween.tween_interval(hover_close_delay)
	_hover_close_tween.tween_callback(_close_if_pointer_away)


func _cancel_hover_close() -> void:
	_kill(_hover_close_tween)


func _close_if_pointer_away() -> void:
	if _pinned:
		return

	# A slider takes the pointer off the panel and a drag can stray, so the close waits for both.
	if _is_pointer_over_menu() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_schedule_hover_close()

		return

	_set_open(false)


func _is_pointer_over_menu() -> bool:
	var pointer := get_global_mouse_position()

	if not panel.visible:
		return cog_button.get_global_rect().has_point(pointer)

	var panel_rect := panel.get_global_rect()
	var cog_rect := cog_button.get_global_rect()

	# The cog's column reaches down to the panel, so the gap and the tail count as the menu.
	var cog_column := cog_rect.expand(Vector2(cog_rect.get_center().x, panel_rect.position.y))

	return cog_column.has_point(pointer) or panel_rect.has_point(pointer)


func _set_open(open: bool) -> void:
	if open == _open:
		return

	_open = open

	if not _open:
		_pinned = false

	_cancel_hover_close()

	var turn_degrees := cog_turn_degrees if _open else -cog_turn_degrees

	_cog_rest_degrees += turn_degrees

	_turn_cog_to(_cog_rest_degrees + _hover_lean_degrees(), cog_turn_seconds)

	if _open:
		_pop_open()
	else:
		_close()


func _pop_open() -> void:
	_restart_panel_tween()

	# A panel reopened mid-close grows on from where it is.
	if not panel.visible:
		panel.visible = true
		panel.scale = Vector2.ONE * panel_closed_scale
		panel.modulate.a = 0.0

	(
		_panel_tween
		. tween_property(panel, "scale", Vector2.ONE, open_seconds)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	_panel_tween.parallel().tween_property(panel, "modulate:a", 1.0, open_fade_seconds)


func _close() -> void:
	_restart_panel_tween()

	(
		_panel_tween
		. tween_property(panel, "scale", Vector2.ONE * panel_closed_scale, close_seconds)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN)
	)
	_panel_tween.parallel().tween_property(panel, "modulate:a", 0.0, close_seconds)
	_panel_tween.tween_callback(panel.hide)


func _lean_cog(lean_degrees: float) -> void:
	_turn_cog_to(_cog_rest_degrees + lean_degrees, cog_lean_seconds)


func _hover_lean_degrees() -> float:
	return cog_hover_degrees if cog_button.is_hovered() else 0.0


func _turn_cog_to(degrees: float, seconds: float) -> void:
	_kill(_cog_tween)

	_cog_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cog_tween.tween_property(cog_button, "rotation_degrees", degrees, seconds)
	_cog_tween.parallel().tween_property(cog_shadow, "rotation_degrees", degrees, seconds)


func _restart_panel_tween() -> void:
	_kill(_panel_tween)

	_panel_tween = create_tween()


func _kill(tween: Tween) -> void:
	if tween != null:
		tween.kill()


func _pivot_cog_at_centre() -> void:
	cog_button.pivot_offset = cog_button.size * 0.5
	cog_shadow.pivot_offset = cog_shadow.size * 0.5


func _anchor_bubble_to_cog_corner() -> void:
	panel.pivot_offset = Vector2(panel.size.x, 0.0)
	tail.position.x = panel.size.x


func _colour_tail_like_panel() -> void:
	var panel_style := panel.get_theme_stylebox(&"panel") as StyleBoxFlat

	assert(panel_style != null, "the settings tail copies a flat panel style")

	tail_border.color = panel_style.border_color
	tail_fill.color = panel_style.bg_color
