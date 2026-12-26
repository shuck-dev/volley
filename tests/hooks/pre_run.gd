extends GutHookScript

## Keeps the player's save and settings files out of the run, and lets CI's missing art pass.

const MissingArtTracker := preload("res://tests/hooks/missing_art_tracker.gd")


func run() -> void:
	_keep_progress_in_memory()
	Settings.keep_in_memory()
	_allow_missing_art()


func _keep_progress_in_memory() -> void:
	SaveManager.set_storage(InMemorySaveStorage.new())
	SaveManager.clear_save()
	SaveManager.unblock_writes()


func _allow_missing_art() -> void:
	var original: GutErrorTracker = gut.error_tracker
	var tracker: GutErrorTracker = MissingArtTracker.new()

	tracker.treat_gut_errors_as = original.treat_gut_errors_as
	tracker.treat_engine_errors_as = original.treat_engine_errors_as
	tracker.treat_push_error_as = original.treat_push_error_as
	tracker.disabled = original.disabled

	GutErrorTracker.deregister_logger(original)
	GutErrorTracker.register_logger(tracker)

	gut.error_tracker = tracker
