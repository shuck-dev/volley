extends GutTest

const SECONDS_AWAY: float = 300.0
const TAG_TIMEOUT_SECONDS: float = 1.0


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	VenueTestHelpers.own_upgrades([UpgradeManager.AUTOPLAY_KEY, UpgradeManager.FEEDER_KEY])


func after_each() -> void:
	ProgressionManager.soul_earned_while_closed = 0

	await get_tree().process_frame


func test_earn_soul_then_close_and_reopen_game() -> void:
	BallManager.load_into_feeder(BallManager.take("ball_alpha"))

	# One soul a second, so the soul paid is the seconds away.
	SaveManager.play_rate.soul_earned = 100.0
	SaveManager.play_rate.seconds_played = 100.0
	SaveManager.play_rate.saved_at = Time.get_unix_time_from_system() - SECONDS_AWAY

	ProgressionManager.soul_earned_while_closed = PostSessionRewards.pay()

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var tag: BarTag = VenueTestHelpers.find_in_venue(venue, "ReturnTag")
	var risen: bool = await wait_until(func() -> bool: return tag.visible, TAG_TIMEOUT_SECONDS)

	assert_true(risen, "the tag rises")
	assert_eq(tag.label.text, "+300 soul while you were away\n1 ball left in the feeder")
