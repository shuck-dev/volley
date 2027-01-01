extends GutTest

const CENTRE := Vector2(100.0, 50.0)
const GAP := SavedBallLoader.SPREAD_GAP


func test_missed_balls_lie_evenly_either_side_of_centre() -> void:
	assert_eq(SavedBallLoader.spread_position(CENTRE, 0, 2), CENTRE + Vector2(-0.5 * GAP, 0.0))
	assert_eq(SavedBallLoader.spread_position(CENTRE, 1, 2), CENTRE + Vector2(0.5 * GAP, 0.0))


func test_missed_balls_fill_first_row_when_there_are_enough_for_two() -> void:
	var two_full_rows: int = SavedBallLoader.SPREAD_COLUMNS * 2

	assert_eq(
		SavedBallLoader.spread_position(CENTRE, 0, two_full_rows), CENTRE + Vector2(-GAP, 0.0)
	)


func test_missed_ball_lies_on_next_row_when_first_row_is_full() -> void:
	var first_on_next_row: int = SavedBallLoader.SPREAD_COLUMNS
	var count: int = first_on_next_row + 1

	assert_eq(
		SavedBallLoader.spread_position(CENTRE, first_on_next_row, count),
		CENTRE + Vector2(0.0, -GAP)
	)
