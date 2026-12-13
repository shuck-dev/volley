## How many balls Sam can keep in play, which the Balls in Play upgrade raises.

class_name SamRoom
extends RefCounted


## Whether Sam can take another ball while `in_play` of his balls are already in play.
static func allows_another_ball(in_play: int, extra_balls: float) -> bool:
	return in_play < 1 + roundi(extra_balls)


## Whether Sam can take another ball now, counting `held` balls the player carries as his.
static func has_room(held: int) -> bool:
	var in_play: int = held

	for ball: Ball in BallTracker.get_balls():
		var is_in_play: bool = (
			ball.play_state == Ball.PlayState.PLAY_NORMAL
			or ball.play_state == Ball.PlayState.PLAY_ARC
		)

		# An effect's temporary ball is not Sam's, so it takes none of his room.
		if is_in_play and not ball.is_temporary:
			in_play += 1

	var extra_balls: float = UpgradeManager.get_bonus(UpgradeManager.BALLS_IN_PLAY_KEY)

	return allows_another_ball(in_play, extra_balls)
