class_name SoulPurchaseHandler
extends Node

signal purchase_completed

## Width in pixels the motes' spawn points spread over, so they arrive as a stream.
@export var spawn_spread := 600.0

## Speed purchase motes fly at, in pixels per second.
@export var mote_speed := 1800.0

## Degrees either side of the line to its destination a mote may launch at.
@export var launch_spread_degrees := 45.0

## Draws motes headed for the item, above the shop.
@export var outbound_field: SoulMoteField

## Draws refund motes leaving the item, behind the shop.
@export var returning_field: SoulMoteField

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


## Sends back every soul taken before a complete purchase.
func refund(origin: Vector2) -> void:
	if _purchase == null:
		return

	var flight: SoulFlight = _purchase

	_purchase = null

	flight.refund(origin, _spawn_position)

	if flight.is_active():
		await flight.settled


## The bought item is settled, so the soul it cost is spent and its flight is done.
func settle_purchase() -> void:
	if _purchase != null:
		_purchase.queue_free()

	_purchase = null


func _add_flight() -> SoulFlight:
	var flight := SoulFlight.new(outbound_field, returning_field, mote_speed, launch_spread_degrees)

	add_child(flight)

	flight.settled.connect(_on_flight_settled)

	return flight


func _on_flight_settled(flight: SoulFlight) -> void:
	if flight == _purchase:
		purchase_completed.emit()

		return

	flight.queue_free()


func _spawn_position() -> Vector2:
	var sideways := randf_range(-spawn_spread, spawn_spread) * 0.5

	return spawn_point.global_position + Vector2(sideways, 0.0)
