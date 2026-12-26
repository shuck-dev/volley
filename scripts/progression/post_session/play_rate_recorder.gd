## Measures what the court earns while autoplay plays with no help from the player.

class_name PlayRateRecorder
extends Node

## The court whose play is measured.
@export var court: Court

## Carries the balls the player picks up.
@export var drag_controller: ItemDragController


func _ready() -> void:
	EconomyManager.soul_earned.connect(_on_soul_earned)
	BallTracker.ball_missed.connect(_on_ball_missed)


func _physics_process(delta: float) -> void:
	if _is_recording():
		SaveManager.play_rate.record_play(BallTracker.count_owned_balls_in_play(), delta)


func _is_recording() -> bool:
	return court.autoplay_controller.is_enabled() and not drag_controller.is_holding()


func _on_soul_earned(points: int) -> void:
	if _is_recording() and not _is_only_temporary_play():
		SaveManager.play_rate.record_soul(points)


# Play with only temporary balls records no time, so its soul would push the rate up.
# With no ball in play soul still counts, as an owned ball's motes can land after its miss.
func _is_only_temporary_play() -> bool:
	return BallTracker.has_ball_in_play() and BallTracker.count_owned_balls_in_play() == 0


func _on_ball_missed(ball: Ball) -> void:
	if _is_recording() and not ball.is_temporary:
		SaveManager.play_rate.record_miss()
