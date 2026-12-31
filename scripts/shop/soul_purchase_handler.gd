## Flies soul out for a purchase and back for its refund.

class_name SoulPurchaseHandler
extends Node

signal purchase_completed

## Width in pixels the motes' spawn points spread over, so they arrive as a stream.
@export var spawn_spread := 600.0

## Speed purchase motes fly at, in pixels per second.
@export var mote_speed := 1800.0

## Degrees either side of the line to its destination a mote may launch at.
@export var launch_spread_degrees := 45.0

## The field that draws motes flying to the item.
@export var outbound_field: SoulMoteField

## The field that draws refund motes flying from the item.
@export var returning_field: SoulMoteField

@export_group("Sounds")
## Plays as each mote of a purchase or refund sets off.
@export var release_sound: PitchedSound

## Plays as each mote of a purchase or refund lands.
@export var landing_sound: PitchedSound

## Runs while any purchase or refund has motes in flight.
@export var flight_sound: LoopingSound

## Where motes leave from.
var spawn_point: Node2D

var _purchase: SoulFlight = null


## Drains [param price] from the counter to [param target], one mote per denomination.
func drain_soul_purchase(target: Vector2, price: int) -> void:
	# One purchase at a time, as a second drain would orphan the flight paying for the first.
	if _purchase != null:
		return

	var values: Array[int] = SoulMath.split(price)

	# A free item has no soul to move, so the purchase is already done.
	if values.is_empty():
		purchase_completed.emit()

		return

	_purchase = _add_flight()

	_purchase.drain(target, values, _spawn_position)
	_refresh_flight_sound()


## Sends back every soul taken before a complete purchase.
func refund(origin: Vector2) -> void:
	if _purchase == null:
		return

	var flight: SoulFlight = _purchase

	_purchase = null

	flight.refund(origin, _spawn_position)
	_refresh_flight_sound()

	if flight.is_active():
		await flight.settled


## Spends the purchase's soul, now that the player has the item.
func commit_purchase() -> void:
	# A free item has no soul to move, so it has no flight.
	if _purchase == null:
		return

	_purchase.spend_reserved()
	_purchase.queue_free()
	_purchase = null


func _add_flight() -> SoulFlight:
	var flight := SoulFlight.new(outbound_field, returning_field, mote_speed, launch_spread_degrees)

	add_child(flight)

	flight.settled.connect(_on_flight_settled)
	flight.mote_launched.connect(_on_mote_launched)
	flight.mote_landed.connect(_on_mote_landed)

	# A flight freed before it settles never announces it, so its exit refreshes the loop too.
	flight.tree_exited.connect(_refresh_flight_sound, CONNECT_DEFERRED)

	return flight


func _on_flight_settled(flight: SoulFlight) -> void:
	_refresh_flight_sound()

	if flight == _purchase:
		purchase_completed.emit()

		return

	flight.queue_free()


func _refresh_flight_sound() -> void:
	var is_any_flying := get_children().any(
		func(child: Node) -> bool:
			var flight := child as SoulFlight

			return flight != null and flight.is_active()
	)

	flight_sound.set_running(is_any_flying)


func _spawn_position() -> Vector2:
	var sideways := randf_range(-spawn_spread, spawn_spread) * 0.5

	return spawn_point.global_position + Vector2(sideways, 0.0)


func _on_mote_launched() -> void:
	release_sound.play_varied()


func _on_mote_landed() -> void:
	landing_sound.play_varied()
