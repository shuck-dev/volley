extends GutHookScript

## Swaps in the tracker so tests do not fail on art that CI checks out without.

const MissingArtTracker := preload("res://tests/hooks/missing_art_tracker.gd")


func run() -> void:
	var original: GutErrorTracker = gut.error_tracker
	var tracker: GutErrorTracker = MissingArtTracker.new()

	tracker.treat_gut_errors_as = original.treat_gut_errors_as
	tracker.treat_engine_errors_as = original.treat_engine_errors_as
	tracker.treat_push_error_as = original.treat_push_error_as
	tracker.disabled = original.disabled

	GutErrorTracker.deregister_logger(original)
	GutErrorTracker.register_logger(tracker)

	gut.error_tracker = tracker
