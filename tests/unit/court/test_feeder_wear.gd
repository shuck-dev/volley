extends GutTest

var unlocked_notch_cases: Array = (
	ParameterFactory
	. named_parameters(
		["has_broken", "repair_level", "expected"],
		[
			[false, 0, 6],  # never broken
			[true, 0, 1],  # broken with no repair
			[true, 2, 3],  # part repaired
			[true, 5, 6],  # fully repaired
			[true, 9, 6],  # more repair levels than notches
		]
	)
)


func test_knob_unlocks_notches_by_repair_level(
	row: Variant = use_parameters(unlocked_notch_cases)
) -> void:
	assert_eq(FeederWear.unlocked_notches(row.has_broken, row.repair_level, 6), row.expected)


func test_feeder_breaks_when_full_speed_runs_to_limit() -> void:
	var wear := FeederWear.new(10.0, 3, 1.0)

	assert_false(wear.run(6.0, true), "six seconds is under the limit")
	assert_true(wear.run(4.0, true), "ten seconds reaches the limit")


func test_feeder_holds_when_full_speed_is_interrupted() -> void:
	var wear := FeederWear.new(10.0, 3, 1.0)

	wear.run(6.0, true)
	wear.run(1.0, false)

	assert_false(wear.run(6.0, true))


func test_feeder_breaks_when_three_turns_fall_within_window() -> void:
	var wear := FeederWear.new(10.0, 3, 1.0)

	wear.turn(0.0)

	assert_false(wear.turn(0.4), "two turns are under the count")
	assert_true(wear.turn(0.8), "the third turn within a second breaks it")


func test_feeder_holds_when_turns_spread_past_window() -> void:
	var wear := FeederWear.new(10.0, 3, 1.0)

	wear.turn(0.0)
	wear.turn(0.6)

	assert_false(wear.turn(1.2))


func test_feeder_holds_after_wear_clears() -> void:
	var wear := FeederWear.new(10.0, 3, 1.0)

	wear.turn(0.0)
	wear.turn(0.1)
	wear.run(9.0, true)
	wear.clear()

	assert_false(wear.turn(0.2))
	assert_false(wear.run(9.0, true))
