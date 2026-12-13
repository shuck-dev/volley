extends GutTest


func test_partners_default_empty() -> void:
	var partners := PartnersState.new()

	assert_eq(partners.unlocked_partners, [] as Array[StringName])
	assert_eq(partners.active_partner, &"")
	assert_eq(partners.partner_volley_totals, {} as Dictionary[StringName, int])


func test_partners_round_trip() -> void:
	var partners := PartnersState.new()
	partners.unlocked_partners = [&"martha"] as Array[StringName]
	partners.active_partner = &"martha"
	partners.partner_volley_totals = {&"martha": 150} as Dictionary[StringName, int]
	partners.recruit_offered_partners = [&"martha"] as Array[StringName]

	var restored := PartnersState.new()
	restored.apply_save_dict(partners.to_save_dict())

	assert_eq(restored.unlocked_partners, [&"martha"] as Array[StringName])
	assert_eq(restored.active_partner, &"martha")
	assert_eq(restored.partner_volley_totals, {&"martha": 150} as Dictionary[StringName, int])
	assert_eq(restored.recruit_offered_partners, [&"martha"] as Array[StringName])


func test_partners_missing_keys_use_defaults() -> void:
	var restored := PartnersState.new()
	restored.apply_save_dict({})

	assert_eq(restored.unlocked_partners, [] as Array[StringName])
	assert_eq(restored.active_partner, &"")
	assert_eq(restored.partner_volley_totals, {} as Dictionary[StringName, int])


func test_partners_clear() -> void:
	var partners := PartnersState.new()
	partners.unlocked_partners = [&"martha"] as Array[StringName]
	partners.active_partner = &"martha"
	partners.partner_volley_totals = {&"martha": 150} as Dictionary[StringName, int]
	partners.clear()

	assert_eq(partners.unlocked_partners, [] as Array[StringName])
	assert_eq(partners.active_partner, &"")
	assert_eq(partners.partner_volley_totals, {} as Dictionary[StringName, int])


func test_partners_cleared_dict_round_trip_keeps_fields_empty() -> void:
	var partners := PartnersState.new()
	partners.unlocked_partners = [&"martha"] as Array[StringName]
	partners.clear()

	var cleared_json := JSON.stringify(partners.to_save_dict())
	var parsed: Variant = JSON.parse_string(cleared_json)
	var loaded := PartnersState.new()
	loaded.apply_save_dict(parsed)

	assert_eq(loaded.unlocked_partners, [] as Array[StringName])
	assert_eq(loaded.active_partner, &"")
