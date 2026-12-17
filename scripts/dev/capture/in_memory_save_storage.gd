## Keeps the save in memory, so a capture leaves the player's save file untouched.

class_name InMemorySaveStorage
extends SaveStorage

var _content := ""


## Keeps the text in memory only, and always succeeds.
func write(content: String) -> bool:
	_content = content

	return true


## Returns the text last written, empty before any write.
func read() -> String:
	return _content
