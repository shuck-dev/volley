class_name PartnersState
extends SaveSlice

var recruit_offered_partners: Array[StringName] = []
var unlocked_partners: Array[StringName] = []
var active_partner: StringName = &""
var partner_volley_totals: Dictionary[StringName, int] = {}


## Leaves no partner offered, recruited or active.
func clear() -> void:
	recruit_offered_partners = []
	unlocked_partners = []
	active_partner = &""
	partner_volley_totals = {}


## Writes the partner progress as plain data.
func to_save_dict() -> Dictionary:
	return {
		"recruit_offered_partners": recruit_offered_partners,
		"unlocked_partners": unlocked_partners,
		"active_partner": active_partner,
		"partner_volley_totals": partner_volley_totals,
	}


## Restores the partners from the data, converting plain strings back to names.
func apply_save_dict(data: Dictionary) -> void:
	recruit_offered_partners = _to_typed_string_name_array(
		read_array(data, "recruit_offered_partners")
	)
	unlocked_partners = _to_typed_string_name_array(read_array(data, "unlocked_partners"))
	active_partner = read_string_name(data, "active_partner")
	partner_volley_totals = _to_typed_string_name_dict(read_dict(data, "partner_volley_totals"))


static func _to_typed_string_name_array(raw: Array) -> Array[StringName]:
	var typed: Array[StringName] = []
	typed.assign(raw)

	return typed


static func _to_typed_string_name_dict(raw: Dictionary) -> Dictionary[StringName, int]:
	var typed: Dictionary[StringName, int] = {}
	typed.assign(raw)

	return typed
