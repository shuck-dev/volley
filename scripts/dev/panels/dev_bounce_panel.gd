class_name DevBouncePanel
extends VBoxContainer

@export var bounce_overlay: DevBounceOverlay
@export var soul_bound_overlay: SoulBoundOverlay
@export var arc_travel_overlay: ArcTravelOverlay
@export var ball_name_overlay: BallNameOverlay

var _drag := DraggableBehaviour.new()
var _rows: GridContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_constant_override("separation", 2)
	_build_checks()


func _gui_input(event: InputEvent) -> void:
	if _drag.try_start(self, event):
		accept_event()


func _input(event: InputEvent) -> void:
	if _drag.update(self, event):
		get_viewport().set_input_as_handled()


func _build_checks() -> void:
	_rows = GridContainer.new()
	_rows.columns = 2
	_rows.add_theme_constant_override("h_separation", 16)

	add_child(_rows)

	_add_checkbox("Show Cone Overlay", _on_cone_toggled)
	_add_checkbox("Show Soul Bound", _on_soul_bound_toggled)
	_add_checkbox("Show Arc Travel", _on_arc_travel_toggled)
	_add_checkbox("Show Ball Names", _on_ball_names_toggled)
	_add_checkbox("Cone follows last hit", _on_cone_follow_toggled)


func _add_checkbox(text: String, handler: Callable) -> Label:
	var checkbox := CheckBox.new()
	checkbox.text = text
	checkbox.button_pressed = false
	checkbox.focus_mode = Control.FOCUS_NONE
	checkbox.toggled.connect(handler)

	_rows.add_child(checkbox)

	var detail := Label.new()
	detail.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	_rows.add_child(detail)

	return detail


func _on_cone_toggled(pressed: bool) -> void:
	bounce_overlay.set_dev_visible(pressed)


func _on_soul_bound_toggled(pressed: bool) -> void:
	soul_bound_overlay.set_dev_visible(pressed)


func _on_arc_travel_toggled(pressed: bool) -> void:
	arc_travel_overlay.set_dev_visible(pressed)


func _on_ball_names_toggled(pressed: bool) -> void:
	ball_name_overlay.set_dev_visible(pressed)


func _on_cone_follow_toggled(pressed: bool) -> void:
	bounce_overlay.follow_last_hit = pressed
	bounce_overlay.queue_redraw()
