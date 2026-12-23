## Takes the dog's load to the feeder while it has room, or next to Sam when it has none.

class_name Courier
extends Node

## Finds the feeder standing in the venue.
@export var placement_link: PlacementLink


## Where a load goes now, which changes as the feeder fills and empties.
func destination() -> Vector2:
	return _feeder().global_position if feeder_room() > 0 else BallTracker.get_ball_drop_point()


## How many more balls the feeder takes, 0 when there is no feeder.
func feeder_room() -> int:
	var feeder: Feeder = _feeder()

	return 0 if feeder == null else feeder.room()


## Whether one more ball fits in this trip.
func has_room_in_trip(carried: CarriedBalls) -> bool:
	return carried.count() < FetchPlanner.trip_size(_capacity(), feeder_room())


## Empties [param carried] into the feeder, resting any ball that no longer fits next to Sam.
func deliver(carried: CarriedBalls) -> void:
	for ball_key: String in carried.keys():
		if feeder_room() > 0:
			BallManager.load_into_feeder(ball_key)
		else:
			BallTracker.rest_next_to_sam(ball_key)

	carried.release_all()


func _capacity() -> int:
	return 1 + roundi(UpgradeManager.get_bonus(UpgradeManager.DOG_CAPACITY_KEY))


func _feeder() -> Feeder:
	return placement_link.find_placed(UpgradeManager.FEEDER_KEY) as Feeder
