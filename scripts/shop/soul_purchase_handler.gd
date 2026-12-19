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
## Runs while a purchase's soul streams into the item.
@export var drain_sound: LoopingSound

## Runs while a refund streams the soul back out.
@export var refund_sound: LoopingSound

## Where motes leave from.
var spawn_point: Node2D

var _purchase: SoulFlight = null


func _ready() -> void:
	outbound_field.flying_changed.connect(drain_sound.set_running)
	returning_field.flying_changed.connect(refund_sound.set_running)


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
