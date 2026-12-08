class_name CatalogState
extends SaveSlice

var bought: Array[StringName] = []


func clear() -> void:
	bought = []


func to_save_dict() -> Dictionary:
	return {
		"bought": bought,
	}


func apply_save_dict(data: Dictionary) -> void:
	bought = []

	var saved_bought: Variant = data.get("bought", [])

	if not saved_bought is Array:
		return

	var saved: Array = saved_bought

	for key: Variant in saved:
		if key is String or key is StringName:
			var text: String = key
			bought.append(StringName(text))
