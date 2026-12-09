## The best rally, shown as a tag over the volley count on hover and the first time a rally beats it.

extends Node

@export var court: Court

## The tag that rises out of the bar to show the best.
@export var tag: BarTag

## The volley count the tag rises above, whose hover shows the best.
@export var anchor: Control

## The upgrade that unlocks seeing the best.
@export var upgrade_key: StringName = &"personal_best_readout"

var _known_best: int = 0
var _announced_this_rally: bool = false
var _is_hovered: bool = false


func _ready() -> void:
	court.personal_volley_best_changed.connect(_on_personal_volley_best_changed)
	court.volley_count_changed.connect(_on_volley_count_changed)
	anchor.mouse_entered.connect(_on_anchor_hovered)
	anchor.mouse_exited.connect(_on_anchor_left)

	# The bar sits after the court in the venue, so the court's opening emit has already passed.
	_known_best = SaveManager.records.personal_volley_best


func _on_personal_volley_best_changed(best: int) -> void:
	var is_new_best := best > _known_best

	_known_best = best

	if not _is_owned():
		return

	# While hovered the tag stays up, so it only updates its number.
	if _is_hovered:
		tag.raise("Best %d" % best, anchor)
	elif is_new_best and not _announced_this_rally:
		_announced_this_rally = true
		tag.pop("New best %d" % best, anchor)


func _on_volley_count_changed(count: int) -> void:
	if count == 0:
		_announced_this_rally = false


func _on_anchor_hovered() -> void:
	_is_hovered = true

	if _is_owned():
		tag.raise("Best %d" % _known_best, anchor)


func _on_anchor_left() -> void:
	_is_hovered = false

	if _is_owned():
		tag.lower()


func _is_owned() -> bool:
	return UpgradeManager.get_level(upgrade_key) > 0
