## The saved records, such as the personal best volley.

class_name RecordsState
extends SaveSlice

var personal_volley_best := 0


## Resets the personal best volley to zero.
func clear() -> void:
	personal_volley_best = 0


## Writes the personal best volley as a plain integer.
func to_save_dict() -> Dictionary:
	return {
		"personal_volley_best": personal_volley_best,
	}


## Restores the personal best volley, zero when absent.
func apply_save_dict(data: Dictionary) -> void:
	personal_volley_best = read_int(data, "personal_volley_best")
