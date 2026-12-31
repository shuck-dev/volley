## The debug menu's live table of the balls in the venue, one row each.

class_name DevBallStatePanel
extends DevTable


func _physics_process(_delta: float) -> void:
	if is_visible_in_tree():
		_refresh()


func _refresh() -> void:
	var rows: Array[PackedStringArray] = []

	for ball: Ball in BallTracker.get_balls():
		rows.append(_describe(ball))

	show_rows(rows)


func _describe(ball: Ball) -> PackedStringArray:
	var state_name: String = Ball.PlayState.find_key(ball.play_state)

	return [
		ball.ball_key,
		state_name.capitalize(),
		(
			"%d (%.0f to %.0f)"
			% [ball.pace.current_tier, ball.pace.tier_floor, ball.pace.tier_ceiling]
		),
		"%.0f" % ball.pace.speed,
		"%.0f, %.0f" % [ball.position.x, ball.position.y],
	]
