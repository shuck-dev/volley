extends GutTest

const SECONDS_AWAY: float = 600.0
const TAG_TIMEOUT_SECONDS: float = 1.0


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	VenueTestHelpers.own_upgrades([UpgradeManager.HELPING_HAND_KEY])

	# The test run starts from a cleared save, which counts as new.
	SaveManager.is_new_save = false


func after_each() -> void:
	ProgressionManager.soul_earned_while_closed = 0
	SaveManager.is_new_save = true

	await get_tree().process_frame


func test_reopen_game_and_see_soul_earned_while_closed_and_ball_in_play() -> void:
	BallManager.activate(BallManager.take("ball_alpha"))

	# One soul a second, so the soul paid is the seconds away.
	SaveManager.play_rate.soul_earned = 100.0
	SaveManager.play_rate.seconds_played = 100.0
	SaveManager.play_rate.saved_at = Time.get_unix_time_from_system() - SECONDS_AWAY

	ProgressionManager.pay_for_time_closed()

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var tag: BarTag = VenueTestHelpers.find_in_venue(venue, "ReturnTag")
	var risen: bool = await wait_until(func() -> bool: return tag.visible, TAG_TIMEOUT_SECONDS)

	assert_true(risen, "the tag rises")
	assert_eq(tag.label.text, "+600 soul while you were away", "it says what was earned")
	assert_true(BallTracker.has_ball_in_play(), "the ball Sam never missed is still in play")
