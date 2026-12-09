## The scoreboard's row of readouts, showing a divider only where it falls between two visible readouts.

class_name ScoreboardRow
extends HBoxContainer


func _notification(what: int) -> void:
	if what == NOTIFICATION_PRE_SORT_CHILDREN:
		_place_dividers()


func _place_dividers() -> void:
	var has_readout_before := false
	var waiting_divider: ColorRect = null

	for child: Node in get_children():
		var divider := child as ColorRect

		if divider != null:
			divider.visible = false

			if has_readout_before and waiting_divider == null:
				waiting_divider = divider

			continue

		var readout := child as Control

		if readout == null or not readout.visible:
			continue

		if waiting_divider != null:
			waiting_divider.visible = true
			waiting_divider = null

		has_readout_before = true
