## The soul of every mote in flight, kept in arrival order so the motes that are due land first.

class_name SoulLandingSchedule
extends RefCounted

var _arrivals := PackedFloat64Array()
var _souls := PackedInt64Array()


## Books [param soul] to land at [param arrival], in seconds on the caller's clock.
func book(arrival: float, soul: int) -> void:
	var index := _arrivals.bsearch(arrival, false)

	_arrivals.insert(index, arrival)
	_souls.insert(index, soul)


## Removes every booking due by [param now] and returns their soul, zero when none is due.
func land_due(now: float) -> int:
	var due_count := _arrivals.bsearch(now, false)

	if due_count == 0:
		return 0

	var total := 0

	for index in due_count:
		total += _souls[index]

	_arrivals = _arrivals.slice(due_count)
	_souls = _souls.slice(due_count)

	return total


## How many booked motes have yet to land.
func size() -> int:
	return _arrivals.size()


## True when no booked mote is left to land.
func is_empty() -> bool:
	return _arrivals.is_empty()
