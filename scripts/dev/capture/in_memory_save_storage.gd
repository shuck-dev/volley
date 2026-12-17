## Keeps the save in memory, so a capture leaves the player's save file untouched.

class_name InMemorySaveStorage
extends SaveStorage

var _content := ""


func write(content: String) -> bool:
	_content = content

	return true


func read() -> String:
	return _content
