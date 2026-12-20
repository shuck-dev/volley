## A tag that rises out from behind a control, and sinks back behind it.

class_name BarTag
extends PanelContainer

## The control the tag hides behind and rises out of.
@export var rises_from: Control

## The label carrying the tag's words.
@export var label: Label

## Seconds the tag takes to rise or sink.
@export var travel_seconds: float = 0.25

## Seconds a popped tag stays up.
@export var hold_seconds: float = 1.4

var _tween: Tween


func _ready() -> void:
	assert(rises_from != null, "%s needs a control to rise out of" % name)
	assert(label != null, "%s needs a label for its words" % name)

	visible = false


## Raises the tag with [param text] above [param over], holds it, then sinks it back.
func pop(text: String, over: Control) -> void:
	_rise(text, over)
	_tween.tween_interval(hold_seconds)
	_sink_after_rise()


func _rise(text: String, over: Control) -> void:
	label.text = text
	reset_size()
	ScreenPixelSnap.snap_size(self)

	var hidden_y := _hidden_y()
	var anchor := over if over.is_visible_in_tree() else rises_from

	global_position.x = anchor.get_global_rect().get_center().x - size.x * 0.5

	# A tag already up rises from where it is, so a repeat holds it up without a jump.
	if not visible:
		global_position.y = hidden_y
		modulate.a = 0.0
		visible = true

	global_position = ScreenPixelSnap.snapped_position(self, global_position)

	var shown_y := (
		ScreenPixelSnap.snapped_position(self, Vector2(global_position.x, hidden_y - size.y)).y
	)

	_restart_tween()
	(
		_tween
		. tween_property(self, "global_position:y", shown_y, travel_seconds)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)

	# A tag wider than what it rises from would show its ends while hidden, so it fades as it travels.
	_tween.parallel().tween_property(self, "modulate:a", 1.0, travel_seconds)


func _sink_after_rise() -> void:
	(
		_tween
		. tween_property(self, "global_position:y", _hidden_y(), travel_seconds)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN)
	)
	_tween.parallel().tween_property(self, "modulate:a", 0.0, travel_seconds)
	_tween.tween_callback(hide)


func _restart_tween() -> void:
	if _tween != null:
		_tween.kill()

	_tween = create_tween()


func _hidden_y() -> float:
	return rises_from.get_global_rect().position.y
