extends GutTest

var _layout := HopperLayout.new()


func before_each() -> void:
	_layout.capacity = 3
	_layout.balls_per_tube = 3
	_layout.tube_width = 28.0
	_layout.foot = Vector2.ZERO


func test_starting_capacity_fits_one_tube() -> void:
	assert_eq(_layout.tube_count(), 1)


func test_full_capacity_takes_four_tubes() -> void:
	_layout.capacity = 12

	assert_eq(_layout.tube_count(), 4)


func test_capacity_between_tubes_takes_the_next_tube() -> void:
	_layout.capacity = 7

	assert_eq(_layout.tube_count(), 3)
