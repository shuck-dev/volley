## Builds and reads the keys that name ball copies.

class_name BallKey
extends RefCounted

static var _digits_only := _compile("^\\d+$")
static var _numeric_suffix := _compile("_\\d+$")


## True when the key is the item type, an underscore and digits.
static func is_instance(item_type: String, key: String) -> bool:
	var prefix := item_type + "_"

	if not key.begins_with(prefix):
		return false

	return _digits_only.search(key.substr(prefix.length())) != null


## Returns the first key for the item type with a numeric suffix not in [param existing_keys].
static func generate(item_type: String, existing_keys: Dictionary) -> String:
	var suffix := 1

	while existing_keys.has("%s_%d" % [item_type, suffix]):
		suffix += 1

	return "%s_%d" % [item_type, suffix]


## Strips a trailing underscore and digits from an instance key, leaving any other key as it is.
static func base_key(instance_key: String) -> String:
	var result := _numeric_suffix.search(instance_key)

	if result:
		return instance_key.substr(0, result.get_start())

	return instance_key


static func _compile(pattern: String) -> RegEx:
	var regex := RegEx.new()
	regex.compile(pattern)

	return regex
