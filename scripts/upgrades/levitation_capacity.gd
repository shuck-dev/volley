## How many balls Sam can levitate at once, which the Ball Levitation upgrade raises.

class_name LevitationCapacity
extends RefCounted


## Whether [param levitating] of Sam's balls fill his capacity, one ball plus each extra one bought.
static func is_full_at(levitating: int, extra_balls: float) -> bool:
	return levitating >= 1 + roundi(extra_balls)


## Whether Sam is at levitation capacity now, counting [param held_count] balls the player carries.
static func is_full(held_count: int) -> bool:
	var levitating: int = held_count + BallTracker.count_owned_balls_in_play()
	var extra_balls: float = UpgradeManager.get_bonus(UpgradeManager.BALL_LEVITATION_KEY)

	return is_full_at(levitating, extra_balls)
