extends GutTest

const DIGITS := SegmentDisplay.DIGIT_SEGMENTS


func test_display_leaves_leading_digits_dark() -> void:
	assert_eq(SegmentDisplay.segments_for(47, 3), [0, DIGITS[4], DIGITS[7]])


func test_display_shows_all_nines_when_number_passes_largest_it_holds() -> void:
	assert_eq(SegmentDisplay.segments_for(100, 2), [DIGITS[9], DIGITS[9]])
