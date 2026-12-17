class_name SaveStorage
extends RefCounted


func write(_content: String) -> bool:
	return false


func read() -> String:
	return ""


## Returns backup contents newest first, with an empty string for a slot holding none.
func read_fallbacks() -> Array[String]:
	return []
