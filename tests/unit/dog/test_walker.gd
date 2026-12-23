extends GutTest

const FLOOR_Y: float = 390.0
const REST_Y: float = 306.0


func test_depth_runs_from_zero_on_floor_to_one_at_rest_point(
	row = use_parameters(_depth_rows())
) -> void:
	assert_almost_eq(Walker.depth_at(row.height, FLOOR_Y, REST_Y), row.depth, 0.001)


func test_depth_is_zero_when_rest_point_is_on_floor() -> void:
	assert_eq(Walker.depth_at(FLOOR_Y, FLOOR_Y, FLOOR_Y), 0.0)


func _depth_rows() -> Array:
	return (
		ParameterFactory
		. named_parameters(
			["height", "depth"],
			[
				[FLOOR_Y, 0.0],
				[348.0, 0.5],
				[REST_Y, 1.0],
				[FLOOR_Y + 10.0, 0.0],  # in front of the floor line
				[REST_Y - 10.0, 1.0],  # behind the rest point
			]
		)
	)
