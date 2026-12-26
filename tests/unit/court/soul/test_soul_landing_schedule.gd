extends GutTest


func test_schedule_lands_soul_of_due_motes_when_booked_out_of_order() -> void:
	var schedule := SoulLandingSchedule.new()
	schedule.book(2.0, 10)
	schedule.book(1.0, 5)
	schedule.book(3.0, 7)

	assert_eq(schedule.land_due(2.0), 15)
	assert_eq(schedule.size(), 1)


func test_schedule_lands_mote_due_exactly_now() -> void:
	var schedule := SoulLandingSchedule.new()
	schedule.book(1.0, 4)

	assert_eq(schedule.land_due(1.0), 4)
	assert_true(schedule.is_empty())


func test_schedule_lands_nothing_and_keeps_bookings_when_none_due() -> void:
	var schedule := SoulLandingSchedule.new()
	schedule.book(5.0, 3)

	assert_eq(schedule.land_due(1.0), 0)
	assert_eq(schedule.size(), 1)
