extends GutTest

const MAX_DISTANCE: float = 22.0
const MIN_GAP: float = 4.0


func test_dog_catches_ball_when_in_air_at_mouth(row = use_parameters(_catch_rows())) -> void:
	assert_eq(
		Catcher.is_caught(row.mouth_distance, row.floor_gap, MAX_DISTANCE, MIN_GAP), row.is_caught
	)


func _catch_rows() -> Array:
	return (
		ParameterFactory
		. named_parameters(
			["mouth_distance", "floor_gap", "is_caught"],
			[
				[10.0, 30.0, true],
				[MAX_DISTANCE, 30.0, true],
				[MAX_DISTANCE + 1.0, 30.0, false],
				[10.0, 0.0, false],  # lying on the floor
				[10.0, MIN_GAP, false],
				[10.0, MIN_GAP + 1.0, true],
			]
		)
	)
