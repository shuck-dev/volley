## How many balls Sam can levitate at once, which the Ball Levitation upgrade raises.

class_name LevitationCapacity
extends RefCounted


## Whether `levitating` of Sam's balls fill his capacity, one ball plus each extra ball bought.
static func is_full_at(levitating: int, extra_balls: float) -> bool:
	return levitating >= 1 + roundi(extra_balls)


## Whether Sam is at levitation capacity now, counting `held_count` balls the player carries.
static func is_full(held_count: int) -> bool:
	var levitating: int = held_count

	for ball: Ball in BallTracker.get_balls():
		# An effect's temporary ball is the effect's, so Sam's capacity counts only his own balls.
		if ball.is_in_play() and not ball.is_temporary:
			levitating += 1

	var extra_balls: float = UpgradeManager.get_bonus(UpgradeManager.BALL_LEVITATION_KEY)

	return is_full_at(levitating, extra_balls)
