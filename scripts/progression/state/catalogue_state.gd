class_name CatalogueState
extends SaveSlice

var bought: Array[StringName] = []


func is_bought(key: StringName) -> bool:
	return bought.has(key)


## Records `key` as bought, returning false when it already was.
func record_bought(key: StringName) -> bool:
	if is_bought(key):
		return false

	bought.append(key)

	return true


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
