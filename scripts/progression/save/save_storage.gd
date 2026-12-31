## Where the save text is kept.

class_name SaveStorage
extends RefCounted


## Stores the save text, returning whether it succeeded.
func write(_content: String) -> bool:
	return false


## Returns the stored save text, empty when none exists.
func read() -> String:
	return ""


## Returns backup contents newest first, with an empty string for a slot holding none.
func read_fallbacks() -> Array[String]:
	return []
