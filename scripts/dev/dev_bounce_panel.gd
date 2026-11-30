class_name DevBouncePanel
extends VBoxContainer

var _drag := DraggableBehavior.new()
var _rows: GridContainer
var _curve_readout: Label


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()

		return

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
	_add_checkbox("Show Ball Names", _on_ball_name_toggled)
	_add_checkbox("Cone follows last hit", _on_cone_follow_toggled)
	_curve_readout = _add_checkbox("Show Bend Curve", _on_bend_curve_toggled)
	_curve_readout.text = "No Bend hit yet"
	_curve_readout.visible = false


## Adds a row of checkbox and detail; returns the detail label, blank until a row fills it.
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
	for overlay in get_tree().get_nodes_in_group(&"dev_overlays"):
		if overlay is DevBounceOverlay:
			overlay.set_dev_visible(pressed)

			return


func _on_soul_bound_toggled(pressed: bool) -> void:
	for overlay in get_tree().get_nodes_in_group(&"dev_overlays"):
		if overlay is SoulBoundOverlay:
			overlay.set_dev_visible(pressed)

			return


func _on_arc_travel_toggled(pressed: bool) -> void:
	for overlay in get_tree().get_nodes_in_group(&"dev_overlays"):
		if overlay is ArcTravelOverlay:
			overlay.set_dev_visible(pressed)

			return


func _on_cone_follow_toggled(pressed: bool) -> void:
	for overlay in get_tree().get_nodes_in_group(&"dev_overlays"):
		if overlay is DevBounceOverlay:
			overlay.follow_last_hit = pressed
			overlay.queue_redraw()

			return


func _on_bend_curve_toggled(pressed: bool) -> void:
	for overlay in get_tree().get_nodes_in_group(&"dev_overlays"):
		if overlay is DevBounceOverlay:
			overlay.set_curve_visible(pressed)
			_curve_readout.visible = pressed

			if not overlay.curve_readout_changed.is_connected(_show_curve_readout):
				overlay.curve_readout_changed.connect(_show_curve_readout)

			return


func _show_curve_readout(text: String) -> void:
	_curve_readout.text = text


func _on_ball_name_toggled(pressed: bool) -> void:
	for overlay in get_tree().get_nodes_in_group(&"dev_overlays"):
		if overlay is BallNameOverlay:
			overlay.set_dev_visible(pressed)

			return
