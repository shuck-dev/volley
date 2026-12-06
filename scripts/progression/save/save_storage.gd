class_name SaveStorage
extends RefCounted


func write(_content: String) -> bool:
	return false


func read() -> String:
	return ""


## Returns backup contents, newest first, with empty strings meaning no data at that slot.
## Default is no backups, which FileSaveStorage overrides for rolling backups.
func read_fallbacks() -> Array[String]:
	return []
