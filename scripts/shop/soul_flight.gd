## Streams a purchase's soul from the sign to its item as motes, and turns it all back on a refund.

class_name SoulFlight
extends Node

## Emitted once every mote of this flight has landed.
signal settled(flight: SoulFlight)

## The state of a soul flight depending on if player is still purchasing.
enum State { DRAINING, REFUNDING, SETTLED }

const SPAWN_WINDOW := 0.5

var _outbound: SoulMoteField
var _returning: SoulMoteField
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


## One mote of this flight, counting down to its landing on its own clock.
class FlyingMote:
	var field: SoulMoteField
	var slot := 0
	var soul_value := 0
	var is_returning := false
	var seconds_left := 0.0

	func _init(
		mote_field: SoulMoteField, mote_slot: int, carried_soul: int, returning: bool
	) -> void:
		field = mote_field
		slot = mote_slot
		soul_value = carried_soul
		is_returning = returning

		# Counted here rather than on the field's clock, which restarts whenever the field idles.
		seconds_left = mote_field.arrival_time(mote_slot) - mote_field.now()


## Flies motes on [param outbound_field] to the item and on [param returning_field] back from it.
## Each flies [param speed] pixels a second within [param launch_spread_degrees] of its line.
func _init(
	outbound_field: SoulMoteField,
	returning_field: SoulMoteField,
	speed: float,
	launch_spread_degrees: float
) -> void:
	_outbound = outbound_field
	_returning = returning_field
	_speed = speed
	_launch_spread = deg_to_rad(launch_spread_degrees)


func _enter_tree() -> void:
	SaveManager.lock_save()


func _exit_tree() -> void:
	_settle()


func _process(delta: float) -> void:
	_land_due(delta)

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
	_spawn_position = spawn_position
	_item_position = item

	var owed: int = _spent
	var turned: Array[FlyingMote] = []

	for mote in _motes:
		if not mote.is_returning:
			owed -= mote.soul_value

		turned.append(_turn_back(mote))

	_motes = turned
	_spent = 0

	_queue_release(SoulMath.split(owed))


# A mote already headed home keeps flying, and one headed for the item turns where it is.
func _turn_back(mote: FlyingMote) -> FlyingMote:
	if mote.is_returning:
		return mote

	var turning_point := mote.field.position_of(mote.slot)

	mote.field.retire(mote.slot)

	var sign_point: Vector2 = _spawn_position.call()

	return _fly(mote.field, mote.soul_value, turning_point, sign_point, true)


func _queue_length_on_schedule() -> int:
	if SPAWN_WINDOW <= 0.0:
		return 0

	var elapsed_fraction: float = minf(_elapsed / SPAWN_WINDOW, 1.0)

	return _queue_size - ceili(elapsed_fraction * _queue_size)


func _release_next() -> void:
	var value: int = _queue.pop_front()

	var sign_point: Vector2 = _spawn_position.call()

	if _state == State.REFUNDING:
		_motes.append(_fly(_returning, value, _item_position, sign_point, true))

		return

	_motes.append(_fly(_outbound, value, sign_point, _item_position, false))

	EconomyManager.subtract_soul(value)
	_spent += value


func _fly(
	field: SoulMoteField, soul_value: int, start: Vector2, end: Vector2, is_returning: bool
) -> FlyingMote:
	var toward: Vector2 = (end - start).normalized()
	var launch_direction := toward.rotated(randf_range(-_launch_spread, _launch_spread))
	var slot := field.launch(soul_value, start, end, launch_direction, _speed)

	return FlyingMote.new(field, slot, soul_value, is_returning)


func _land_due(delta: float) -> void:
	var still_flying: Array[FlyingMote] = []

	for mote in _motes:
		mote.seconds_left -= delta

		if mote.seconds_left > 0.0:
			still_flying.append(mote)
		elif mote.is_returning:
			EconomyManager.refund_soul(mote.soul_value)

	_motes = still_flying


func _queue_release(values: Array[int]) -> void:
	_queue = values.duplicate()
	_queue_size = _queue.size()
	_elapsed = 0.0


func _settle_if_done() -> void:
	if is_active() or _state == State.SETTLED:
		return

	_settle()

	# Deferred so a flight that finished spawning synchronously still gets awaited.
	settled.emit.call_deferred(self)


func _settle() -> void:
	if _state == State.SETTLED:
		return

	_state = State.SETTLED

	SaveManager.unlock_save()
	SaveManager.save()
