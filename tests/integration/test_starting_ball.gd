extends GutTest

const CourtScene: PackedScene = preload("res://scenes/court.tscn")
const OldBall: BallDefinition = preload("res://resources/items/old_ball.tres")
const StandardBall: BallDefinition = preload("res://resources/items/standard_ball.tres")

const ProgressionManagerScript: GDScript = preload(
	"res://scripts/progression/progression_manager.gd"
)

const BALL_TIMEOUT_SECONDS: float = 1.0
const OLD_BALL_RADIUS: float = 11.0


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [OldBall, StandardBall])


func test_start_new_game_and_see_old_ball_at_court_centre() -> void:
	var previous_is_new_save: bool = SaveManager.is_new_save

	add_child_autofree(
		BallTestHelpers.RestoreOnFree.new(
			func() -> void: SaveManager.is_new_save = previous_is_new_save
		)
	)

	SaveManager.is_new_save = true

	add_child_autofree(ProgressionManagerScript.new())

	var court: Court = CourtScene.instantiate()
	add_child_autofree(court)

	await wait_until(
		func() -> bool: return BallTracker.get_balls().size() > 0, BALL_TIMEOUT_SECONDS
	)

	assert_eq(BallManager.get_owned_count(OldBall.key), 1, "the old ball is owned")
	assert_eq(BallManager.get_owned_count(StandardBall.key), 0, "only starting balls are given")
	assert_eq(BallTracker.get_balls().size(), 1, "the old ball is in the venue")

	var court_centre := Vector2(court.global_position.x, court.floor_top() - OLD_BALL_RADIUS)
	var ball_position: Vector2 = BallTracker.get_balls()[0].global_position

	assert_almost_eq(
		ball_position, court_centre, Vector2.ONE, "it is on the floor at the centre of the court"
	)
