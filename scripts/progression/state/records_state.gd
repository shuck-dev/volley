## The saved records, such as the personal best volley.

class_name RecordsState
extends SaveSlice

## Emitted when a rally passes the personal best.
signal personal_volley_best_changed(best: int)

var personal_volley_best := 0


## Raises the personal best when [param volley_count] passes it.
func record_volley(volley_count: int) -> void:
	if volley_count <= personal_volley_best:
		return

	personal_volley_best = volley_count

	personal_volley_best_changed.emit(personal_volley_best)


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
