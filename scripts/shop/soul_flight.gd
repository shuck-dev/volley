## Streams a purchase's soul from the sign to its item as motes, and turns it all back on a refund.

class_name SoulFlight
extends Node

## Emitted once every mote of this flight has landed.
signal settled(flight: SoulFlight)

## Emitted as each mote of this flight sets off.
signal mote_launched

## Emitted as each mote of this flight reaches its end.
signal mote_landed

## The state of a soul flight depending on if player is still purchasing.
enum State { DRAINING, REFUNDING, SETTLED }

const SPAWN_WINDOW := 0.5

var _outbound_field: SoulMoteField
var _returning_field: SoulMoteField
var _speed := 0.0
var _launch_spread := 0.0

var _state: State = State.DRAINING
var _spent: int = 0
var _motes: Array[FlyingMote] = []

var _queue: Array[int] = []
var _queue_size: int = 0
var _elapsed: float = 0.0

var _spawn_position: Callable
var _item_position: Vector2


## One mote of this flight, and the field drawing it.
class FlyingMote:
	var field: SoulMoteField
	var flight: SoulMoteFlight
	var is_returning := false

	func _init(
		mote_field: SoulMoteField, mote_flight: SoulMoteFlight, is_heading_home: bool
	) -> void:
		field = mote_field
		flight = mote_flight
		is_returning = is_heading_home

	## The soul this mote holds.
	func soul_value() -> int:
		return flight.soul_value

	## True once the field has landed this mote.
	func has_landed() -> bool:
		return field.has_landed(flight)


## Flies motes on [param outbound_field] to the item and on [param returning_field] back from it.
## Each flies [param speed] pixels a second within [param launch_spread_degrees] of its line.
func _init(
	outbound_field: SoulMoteField,
	returning_field: SoulMoteField,
	speed: float,
	launch_spread_degrees: float
) -> void:
	_outbound_field = outbound_field
	_returning_field = returning_field
	_speed = speed
	_launch_spread = deg_to_rad(launch_spread_degrees)


func _enter_tree() -> void:
	SaveManager.lock_save()


func _exit_tree() -> void:
	# Torn down before it settled, the flight gives back the soul its item never received.
	if _state != State.SETTLED:
		EconomyManager.refund_soul(_soul_owed_back())

	_settle()


func _process(delta: float) -> void:
	_land_due()

	if not _queue.is_empty():
		_elapsed += delta

		while _queue.size() > _queue_length_on_schedule():
			_release_next()

	_settle_if_done()


## Whether soul is still in transit both on purchase and refund.
func is_active() -> bool:
	return not _queue.is_empty() or not _motes.is_empty()


## Streams [param values] out to [param target], debiting each mote's soul as it leaves.
func drain(target: Vector2, values: Array[int], spawn_position: Callable) -> void:
	_spawn_position = spawn_position
	_item_position = target

	_queue_release(values)


## Turns every mote in flight back to the sign, and sends back the soul that already landed.
func refund(item: Vector2, spawn_position: Callable) -> void:
	if _state == State.SETTLED:
		SaveManager.lock_save()

	_state = State.REFUNDING
	set_process(true)

	_spawn_position = spawn_position
	_item_position = item

	# A mote that reached the item is spent, so its soul comes back with the queue.
	_land_due()

	var owed: int = _spent
	var turned: Array[FlyingMote] = []

	for mote in _motes:
		if not mote.is_returning:
			owed -= mote.soul_value()

		turned.append(_turn_back(mote))

	_motes = turned
	_spent = 0

	_queue_release(SoulMath.split(owed))


func _turn_back(mote: FlyingMote) -> FlyingMote:
	if mote.is_returning:
		return mote

	var sign_point: Vector2 = _spawn_position.call()
	var turned := mote.field.redirect(mote.flight, sign_point, _launch_angle(), _speed)

	return FlyingMote.new(mote.field, turned, true)


func _queue_length_on_schedule() -> int:
	var elapsed_fraction: float = minf(_elapsed / SPAWN_WINDOW, 1.0)

	return _queue_size - ceili(elapsed_fraction * _queue_size)


func _release_next() -> void:
	var value: int = _queue.pop_front()

	var sign_point: Vector2 = _spawn_position.call()

	if _state == State.REFUNDING:
		_motes.append(_fly(_returning_field, value, _item_position, sign_point, true))

		return

	_motes.append(_fly(_outbound_field, value, sign_point, _item_position, false))

	EconomyManager.subtract_soul(value)
	_spent += value


func _fly(
	field: SoulMoteField, soul_value: int, start: Vector2, end: Vector2, is_heading_home: bool
) -> FlyingMote:
	var flight := field.launch(soul_value, start, end, _launch_angle(), _speed)

	mote_launched.emit()

	return FlyingMote.new(field, flight, is_heading_home)


func _launch_angle() -> float:
	return randf_range(-_launch_spread, _launch_spread)


func _land_due() -> void:
	var still_flying: Array[FlyingMote] = []

	for mote in _motes:
		if not mote.has_landed():
			still_flying.append(mote)

			continue

		mote_landed.emit()

		if mote.is_returning:
			EconomyManager.refund_soul(mote.soul_value())

	_motes = still_flying


func _queue_release(values: Array[int]) -> void:
	_queue = values.duplicate()
	_queue_size = _queue.size()
	_elapsed = 0.0


func _soul_owed_back() -> int:
	if _state == State.DRAINING:
		return _spent

	var owed := 0

	for value in _queue:
		owed += value

	for mote in _motes:
		owed += mote.soul_value()

	return owed


func _settle_if_done() -> void:
	if is_active() or _state == State.SETTLED:
		return

	_settle()

	# Deferred so a flight that finished spawning synchronously still gets awaited.
	_announce_settled.call_deferred()


# A refund in the same frame reopens the flight, which then settles and announces again.
func _announce_settled() -> void:
	if _state == State.SETTLED:
		settled.emit(self)


func _settle() -> void:
	if _state == State.SETTLED:
		return

	_state = State.SETTLED

	set_process(false)

	SaveManager.unlock_save()
	SaveManager.save()
