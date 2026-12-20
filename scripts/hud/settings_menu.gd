## The cog in the top-right corner and the settings panel it pops open and closes.

class_name SettingsMenu
extends Control

@export var cog_button: TextureButton

## The panel the cog shows and hides.
@export var panel: Control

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

var _open := false
var _cog_rest_degrees := 0.0
var _cog_tween: Tween
var _panel_tween: Tween


func _ready() -> void:
	panel.visible = false

	cog_button.pressed.connect(toggle)
	cog_button.mouse_entered.connect(_lean_cog.bind(cog_hover_degrees))
	cog_button.mouse_exited.connect(_lean_cog.bind(0.0))
	cog_button.resized.connect(_pivot_cog_at_centre)
	panel.resized.connect(_pivot_panel_from_top_right)

	_pivot_cog_at_centre()
	_pivot_panel_from_top_right()


func _unhandled_input(event: InputEvent) -> void:
	if _open and event.is_action_pressed(&"ui_cancel"):
		toggle()
		get_viewport().set_input_as_handled()


## Opens the panel when it is closed and closes it when it is open, turning the cog either way.
func toggle() -> void:
	_open = not _open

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
	if _cog_tween != null:
		_cog_tween.kill()

	_cog_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cog_tween.tween_property(cog_button, "rotation_degrees", degrees, seconds)


func _restart_panel_tween() -> void:
	if _panel_tween != null:
		_panel_tween.kill()

	_panel_tween = create_tween()


func _pivot_cog_at_centre() -> void:
	cog_button.pivot_offset = cog_button.size * 0.5


func _pivot_panel_from_top_right() -> void:
	panel.pivot_offset = Vector2(panel.size.x, 0.0)
