## The saved partner progress.

class_name PartnersState
extends SaveSlice

var recruit_offered_partners: Array[StringName] = []
var unlocked_partners: Array[StringName] = []
var active_partner: StringName = &""


## Leaves no partner offered, recruited or active.
func clear() -> void:
	recruit_offered_partners = []
	unlocked_partners = []
	active_partner = &""


## Writes the partner progress as plain data.
func to_save_dict() -> Dictionary:
	return {
		"recruit_offered_partners": recruit_offered_partners,
		"unlocked_partners": unlocked_partners,
		"active_partner": active_partner,
	}


## Restores the partners from the data, converting plain strings back to names.
func apply_save_dict(data: Dictionary) -> void:
	recruit_offered_partners = _to_typed_string_name_array(
		read_array(data, "recruit_offered_partners")
	)

	unlocked_partners = _to_typed_string_name_array(read_array(data, "unlocked_partners"))
	active_partner = read_string_name(data, "active_partner")


static func _to_typed_string_name_array(raw: Array) -> Array[StringName]:
	var typed: Array[StringName] = []
	typed.assign(raw)

	return typed
