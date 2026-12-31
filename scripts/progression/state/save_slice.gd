@abstract class_name SaveSlice
extends RefCounted

## One section of the save file.


## Reads an Array, empty when the key is missing.
static func read_array(data: Dictionary, key: String) -> Array:
	var value: Array = data.get(key, [])

	return value


## Reads a Dictionary, empty when the key is missing.
static func read_dict(data: Dictionary, key: String) -> Dictionary:
	var value: Dictionary = data.get(key, {})

	return value


# Save values are untyped JSON, so the readers below convert a Variant on purpose.
@warning_ignore_start("unsafe_call_argument")


## Reads an int, even if JSON gave back a float or bool.
static func read_int(data: Dictionary, key: String, default: int = 0) -> int:
	return int(data.get(key, default))


## Reads a float, coercing an int or bool so a corrupt value still loads.
static func read_float(data: Dictionary, key: String, default: float = 0.0) -> float:
	return float(data.get(key, default))


## Reads a bool, even if JSON gave back a number.
static func read_bool(data: Dictionary, key: String, default: bool = false) -> bool:
	return bool(data.get(key, default))


## Reads a StringName, also accepting a String.
static func read_string_name(
	data: Dictionary, key: String, default: StringName = &""
) -> StringName:
	return StringName(data.get(key, default))


@warning_ignore_restore("unsafe_call_argument")


## The part of the slice that is worth a save when it changes.
func progress() -> Dictionary:
	return to_save_dict()


## Returns the slice to its fresh-save state.
@abstract func clear() -> void

## Returns the slice as plain data for the save file.
@abstract func to_save_dict() -> Dictionary

## Restores the slice from [param data], which may be missing keys or hold stale values.
@abstract func apply_save_dict(data: Dictionary) -> void
