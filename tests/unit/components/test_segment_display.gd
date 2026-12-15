extends GutTest


func test_display_shows_all_nines_when_number_passes_largest_it_holds() -> void:
	var nines: Array[int] = []
	nines.resize(SegmentDisplay.MAX_DIGITS)
	nines.fill(SegmentDisplay.DIGIT_SEGMENTS[9])

	assert_eq(SegmentDisplay.segments_for(10_000_000_000, SegmentDisplay.MAX_DIGITS), nines)
