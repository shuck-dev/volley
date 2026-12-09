## A tag that pops up out of the interface bar above a control, holds a moment, and eases back in.

class_name BarTag
extends PanelContainer

## The interface bar the tag hides behind and rises out of.
@export var interface_bar: Control

## The label carrying the tag's words.
@export var label: Label

## Seconds the tag takes to rise or sink.
@export var travel_seconds: float = 0.25

## Seconds the tag stays up.
@export var hold_seconds: float = 1.4

var _tween: Tween


func _ready() -> void:
	assert(interface_bar != null, "%s needs an interface_bar to rise out of" % name)
	assert(label != null, "%s needs a label for its words" % name)

	visible = false


## Raises the tag with `text` above `over`, then sinks it back into the bar.
func pop(text: String, over: Control) -> void:
	label.text = text
	reset_size()

	var hidden_y := interface_bar.get_global_rect().position.y
	var raised_y := hidden_y - size.y

	global_position.x = over.get_global_rect().get_center().x - size.x * 0.5

	# A tag already up rises from where it is, so a repeat pop holds it up without a jump.
	if not visible:
		global_position.y = hidden_y
		visible = true

	if _tween != null:
		_tween.kill()

	_tween = create_tween()
	(
		_tween
		. tween_property(self, "global_position:y", raised_y, travel_seconds)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	_tween.tween_interval(hold_seconds)
	(
		_tween
		. tween_property(self, "global_position:y", hidden_y, travel_seconds)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN)
	)
	_tween.tween_callback(hide)
