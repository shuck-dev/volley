## The scoreboard's autoplay lamp, with a tag each time autoplay switches on or off.

extends VBoxContainer

@export var court: Court

## The lamp that glows while autoplay is on.
@export var lamp: ScoreboardLamp

## The tag that pops out of the bar when autoplay switches.
@export var tag: BarTag


func _ready() -> void:
	court.auto_play_changed.connect(_on_auto_play_changed)


func _on_auto_play_changed(is_active: bool) -> void:
	if is_active == lamp.is_lit:
		return

	lamp.is_lit = is_active
	tag.pop("Autoplay on" if is_active else "Autoplay off", self)
