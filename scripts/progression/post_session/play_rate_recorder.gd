## Measures how much soul the player earns and how often Sam misses while the game is open.

class_name PlayRateRecorder
extends Node

## Seconds of play after which older play counts half as much.
@export var half_life_seconds := 600.0


func _ready() -> void:
	# A venue node starts after the managers pay for the absence, so that pay stays out of the rate.
	EconomyManager.soul_earned.connect(_on_soul_earned)
	BallTracker.ball_missed.connect(_on_ball_missed)
	SaveManager.saving.connect(_on_saving)


func _physics_process(delta: float) -> void:
	var ball_count: int = BallTracker.count_owned_balls_in_play()

	# Unless the dog refills the feeder, time away skips idle time, so counting it cuts pay twice.
	if ball_count == 0:
		return

	SaveManager.play_rate.record_time(delta, half_life_seconds)
	SaveManager.play_rate.misses.record_time(ball_count, delta, half_life_seconds)


func _on_soul_earned(points: int) -> void:
	SaveManager.play_rate.record_soul(points)


func _on_ball_missed(ball: Ball) -> void:
	# A ball already missed can cross the miss zone again, and by then it is loose.
	if ball.is_temporary or not BallManager.is_on_court(ball.ball_key):
		return

	# The missed ball has already left play, so it is counted back in.
	SaveManager.play_rate.misses.record_miss(BallTracker.count_owned_balls_in_play() + 1)


func _on_saving() -> void:
	SaveManager.play_rate.record_save(Time.get_unix_time_from_system())
