## Where the save text is kept.

class_name SaveStorage
extends RefCounted


## Stores the save text, returning whether it succeeded.
func write(_content: String) -> bool:
	return false


## Returns the stored save text, empty when none exists.
func read() -> String:
	return ""


## Returns other copies of the save newest first, with empty ones omitted.
func read_fallbacks() -> Array[String]:
	return []
