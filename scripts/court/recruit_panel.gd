extends HBoxContainer

## Offers the player a partner to recruit.

## Tries to recruit the offered partner when pressed.
@export var recruit_button: Button

## Plays when a partner is recruited.
@export var recruit_sound: AudioStreamPlayer

var _pending_partner_key: StringName = &""


func _ready() -> void:
	visible = false
	recruit_button.pressed.connect(_on_recruit_pressed)
	ProgressionManager.partner_recruit_available.connect(_on_partner_recruit_available)
	ProgressionManager.partner_recruited.connect(_on_partner_recruited)

	for partner in ProgressionManager.get_open_recruit_offers():
		_on_partner_recruit_available(partner)


func _on_partner_recruit_available(partner: PartnerDefinition) -> void:
	_pending_partner_key = partner.key
	recruit_button.text = "Recruit %s · %d Soul" % [partner.display_name, partner.unlock_cost]
	visible = true


func _on_recruit_pressed() -> void:
	if _pending_partner_key != &"":
		ProgressionManager.recruit_partner(_pending_partner_key)


func _on_partner_recruited(_partner_key: StringName) -> void:
	visible = false

	if recruit_sound != null and recruit_sound.stream != null:
		recruit_sound.play()

	_pending_partner_key = &""
