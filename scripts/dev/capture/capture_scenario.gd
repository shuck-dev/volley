## One capture scenario, holding its flags and how it stages progress and triggers events.
## Each is declared beside the code that stages it.

class_name CaptureScenario
extends RefCounted

## The name the scenario is selected by and its output directory carries.
var scenario_name: String

## True when the scenario is captured only when named in [code]--scenarios[/code].
var is_opt_in := false

## True when the capture is taken straight from the trigger, with no settling after it.
var is_moment := false

## Takes no arguments and stages the progress the scenario opens on, or is null for none.
var stage_progress: Callable

## Takes the venue and triggers the scenario on it, or is null when the venue needs no trigger.
var stage_events: Callable


func _init(new_name: String, progress: Callable, events: Callable = Callable()) -> void:
	scenario_name = new_name
	stage_progress = progress
	stage_events = events


## Builds a scenario captured only when named in [code]--scenarios[/code].
static func opt_in(
	new_name: String, progress: Callable, events: Callable = Callable()
) -> CaptureScenario:
	var scenario := CaptureScenario.new(new_name, progress, events)

	scenario.is_opt_in = true

	return scenario


## Builds a scenario captured straight from its trigger.
static func moment(
	new_name: String, progress: Callable, events: Callable = Callable()
) -> CaptureScenario:
	var scenario := CaptureScenario.new(new_name, progress, events)

	scenario.is_moment = true

	return scenario
