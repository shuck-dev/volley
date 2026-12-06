@abstract class_name SaveSlice
extends RefCounted

## One section of the save file, which SaveManager clears, serialises and restores as a unit.

## Returns the slice to its fresh-save state.
@abstract func clear() -> void

## Returns the slice as plain data for the save file.
@abstract func to_save_dict() -> Dictionary

## Restores the slice from `data`, which may be missing keys or hold stale values.
@abstract func apply_save_dict(data: Dictionary) -> void
