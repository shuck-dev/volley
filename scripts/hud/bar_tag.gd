## A tag that rises out of the interface bar above a control, and sinks back into it.

class_name BarTag
extends PanelContainer

## The interface bar the tag hides behind and rises out of.
@export var interface_bar: Control

## The label carrying the tag's words.
@export var label: Label

## Seconds the tag takes to rise or sink.
@export var travel_seconds: float = 0.25

## Seconds a popped tag stays up.
@export var hold_seconds: float = 1.4

var _tween: Tween


func _ready() -> void:
	assert(interface_bar != null, "%s needs an interface_bar to rise out of" % name)
	assert(label != null, "%s needs a label for its words" % name)

	visible = false


## Raises the tag with `text` above `over`, holds it, then sinks it back into the bar.
func pop(text: String, over: Control) -> void:
	_rise(text, over)
	_tween.tween_interval(hold_seconds)
	_sink_after_rise()


## Raises the tag with `text` above `over` and keeps it up until `lower` is called.
func raise(text: String, over: Control) -> void:
	_rise(text, over)


## Sinks a raised tag back into the bar.
func lower() -> void:
	if not visible:
		return

	_restart_tween()
	_sink_after_rise()


func _rise(text: String, over: Control) -> void:
	label.text = text
	reset_size()

	var hidden_y := _hidden_y()
	var anchor := over if over.is_visible_in_tree() else interface_bar

	global_position.x = anchor.get_global_rect().get_center().x - size.x * 0.5

	# A tag already up rises from where it is, so a repeat holds it up without a jump.
	if not visible:
		global_position.y = hidden_y
		visible = true

	_restart_tween()
	(
		_tween
		. tween_property(self, "global_position:y", hidden_y - size.y, travel_seconds)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)


func _sink_after_rise() -> void:
	(
		_tween
		. tween_property(self, "global_position:y", _hidden_y(), travel_seconds)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN)
	)
	_tween.tween_callback(hide)


func _restart_tween() -> void:
	if _tween != null:
		_tween.kill()

	_tween = create_tween()


func _hidden_y() -> float:
	return interface_bar.get_global_rect().position.y
