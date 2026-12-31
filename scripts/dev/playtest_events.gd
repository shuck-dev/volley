## Turns the game's signals into playtest rows, each stamped with the game state it happened in.

class_name PlaytestEvents
extends RefCounted

## The game-state columns every row carries, in the order record writes them.
const STATE_COLUMNS: PackedStringArray = [
	"soul_balance",
	"total_soul_earned",
	"volley_count",
	"balls_in_play",
]

var _log: PlaytestLog
var _volley_count := 0
var _soul_tally := PlaytestSoulTally.new()

var _node_connection_finders: Array[Callable] = [
	_ball_connections,
	_paddle_connections,
	_autoplay_connections,
	_volley_connections,
	_tier_reward_connections,
	_dog_connections,
	_feeder_connections,
	_drag_connections,
	_shop_item_connections,
	_purchase_connections,
]


func _init(playtest_log: PlaytestLog) -> void:
	_log = playtest_log


## Writes the rows that describe the game as the session starts.
func record_start(window_size: Vector2i) -> void:
	_soul_tally.reset(EconomyManager.get_soul_balance(), EconomyManager.get_total_soul_earned())
	_volley_count = 0

	record("recording_started", PlaytestSnapshot.session(window_size))
	record("build", PlaytestSnapshot.build())
	record("hardware", PlaytestSnapshot.hardware())
	record("graphics", PlaytestSnapshot.graphics())
	record("display", PlaytestSnapshot.display())
	record("upgrades", PlaytestSnapshot.upgrades())
	record("balls", PlaytestSnapshot.ball_placements())


## Writes a log row stamped with the soul held, soul earned, volley count and balls in play.
func record(event: String, detail: String = "") -> void:
	flush_soul_gain()

	var state: Array[int] = [
		EconomyManager.get_soul_balance(),
		EconomyManager.get_total_soul_earned(),
		_volley_count,
		BallTracker.count_balls_in_play(),
	]

	_log.write(event, state, detail)


## Writes the soul gained since the last call as one row, doing nothing when none landed.
func flush_soul_gain() -> void:
	var detail := _soul_tally.take_gain()

	if detail != "":
		record(PlaytestSoulTally.GAIN_EVENT, detail)


## Each autoload signal paired with the handler that records it.
func autoload_connections() -> Array[Array]:
	return [
		[BallTracker.ball_added, _on_ball_added],
		[BallTracker.ball_removed, _on_ball_removed],
		[BallTracker.ball_missed, _on_ball_missed],
		[BallTracker.ball_tier_advanced, _on_ball_tier_advanced],
		[EconomyManager.soul_balance_changed, _on_soul_balance_changed],
		[UpgradeManager.upgrade_level_changed, _on_upgrade_level_changed],
		[UpgradeManager.upgrade_revealed, _on_upgrade_revealed],
		[BallManager.item_level_changed, _on_item_level_changed],
		[BallManager.item_placement_changed, _on_item_placement_changed],
		[ProgressionManager.shop_unlocked_changed, _on_shop_unlocked_changed],
		[ProgressionManager.partner_recruit_available, _on_partner_recruit_available],
		[ProgressionManager.partner_recruited, _on_partner_recruited],
		[SaveManager.save_cleared, _on_save_cleared],
		[SaveManager.records.personal_volley_best_changed, _on_personal_volley_best_changed],
	]


## The signals of [param node] paired with their handlers, empty when its type records nothing.
func node_connections(node: Node) -> Array[Array]:
	for finder: Callable in _node_connection_finders:
		var connections: Array[Array] = finder.call(node)

		if not connections.is_empty():
			return connections

	return []


func _ball_connections(node: Node) -> Array[Array]:
	var ball := node as Ball

	if ball == null:
		return []

	return [
		[ball.play_state_changed, _on_ball_play_state_changed.bind(ball)],
		[ball.throw.joined, _on_throw_joined.bind(ball)],
		[ball.throw.settled, _on_throw_settled.bind(ball)],
	]


func _paddle_connections(node: Node) -> Array[Array]:
	var paddle := node as Paddle

	if paddle == null:
		return []

	return [[paddle.paddle_hit, _on_paddle_hit.bind(paddle)]]


func _autoplay_connections(node: Node) -> Array[Array]:
	var autoplay_controller := node as AutoplayController

	if autoplay_controller == null:
		return []

	return [[autoplay_controller.autoplay_toggled, _on_autoplay_toggled]]


func _volley_connections(node: Node) -> Array[Array]:
	var volley := node as Volley

	if volley == null:
		return []

	return [[volley.count_changed, _on_volley_count_changed]]


func _tier_reward_connections(node: Node) -> Array[Array]:
	var tier_reward_handler := node as TierRewardHandler

	if tier_reward_handler == null:
		return []

	return [[tier_reward_handler.payout_computed, _on_payout_computed]]


func _dog_connections(node: Node) -> Array[Array]:
	var dog := node as FetcherDog

	if dog == null:
		return []

	return [[dog.errand_changed, _on_dog_errand_changed]]


func _feeder_connections(node: Node) -> Array[Array]:
	var feeder := node as Feeder

	if feeder == null:
		return []

	return [
		[feeder.served, _on_feeder_served],
		[feeder.broke, _on_feeder_broke],
		[feeder.knob.turned, _on_feeder_knob_turned],
	]


func _drag_connections(node: Node) -> Array[Array]:
	var drag_controller := node as ItemDragController

	if drag_controller == null:
		return []

	return [
		[drag_controller.pickup_started, _on_pickup_started],
		[drag_controller.drop_completed, _on_drop_completed],
	]


func _shop_item_connections(node: Node) -> Array[Array]:
	var shop_item := node as ShopItem

	if shop_item == null:
		return []

	return [
		[shop_item.grabbed, _on_shop_item_grabbed],
		[shop_item.dropped, _on_shop_item_dropped],
		[shop_item.refund_owed, _on_shop_item_refund_owed],
	]


func _purchase_connections(node: Node) -> Array[Array]:
	var purchase_handler := node as SoulPurchaseHandler

	if purchase_handler == null:
		return []

	return [[purchase_handler.purchase_completed, _on_purchase_completed]]


func _on_ball_added(ball: Ball) -> void:
	record("ball_added", _describe_ball(ball))


func _on_ball_removed(ball: Ball) -> void:
	record("ball_removed", "ball=%s" % _ball_name(ball))


func _on_ball_missed(ball: Ball) -> void:
	record("ball_missed", _describe_ball(ball))


func _on_ball_tier_advanced(ball: Ball, new_tier: int) -> void:
	record("ball_tier", "ball=%s tier=%d" % [_ball_name(ball), new_tier])


func _on_ball_play_state_changed(state: Ball.PlayState, ball: Ball) -> void:
	var state_name: String = Ball.PlayState.find_key(state)

	record(
		"ball_state", "ball=%s state=%s %s" % [_ball_name(ball), state_name, _describe_motion(ball)]
	)


func _on_throw_joined(ball: Ball) -> void:
	_record_throw("joined", ball)


func _on_throw_settled(reason: BallThrow.SettleReason, ball: Ball) -> void:
	var reason_name: String = BallThrow.SettleReason.find_key(reason)

	_record_throw(reason_name.to_lower(), ball)


func _record_throw(stage: String, ball: Ball) -> void:
	record("throw_join", "ball=%s stage=%s %s" % [_ball_name(ball), stage, _describe_motion(ball)])


func _on_paddle_hit(ball: Ball, paddle: Paddle) -> void:
	record("paddle_hit", "paddle=%s %s" % [paddle.name, _describe_ball(ball)])


func _on_volley_count_changed(count: int) -> void:
	_volley_count = count


func _on_personal_volley_best_changed(best: int) -> void:
	record("personal_best", "best=%d" % best)


func _on_autoplay_toggled(is_active: bool) -> void:
	record("autoplay_changed", "enabled=%s" % is_active)


func _on_payout_computed(ball: Ball, banked_soul: float, payout: int) -> void:
	var detail := (
		"ball=%s banked_soul=%.1f payout=%d new_multiplier=%.1f"
		% [_ball_name(ball), banked_soul, payout, ball.rally.soul_multiplier]
	)

	record("payout", detail)


func _on_soul_balance_changed(balance: int) -> void:
	var event := _soul_tally.register(balance, EconomyManager.get_total_soul_earned())

	if event != "":
		record(event, "points=%d" % _soul_tally.points)


func _on_upgrade_level_changed(upgrade_key: StringName, level: int) -> void:
	record("upgrade_level", "upgrade=%s level=%d" % [upgrade_key, level])


func _on_upgrade_revealed(upgrade_key: StringName) -> void:
	record("upgrade_revealed", "upgrade=%s" % upgrade_key)


func _on_item_level_changed(ball_key: String) -> void:
	record("item_level", "ball=%s level=%d" % [ball_key, BallManager.get_level(ball_key)])


func _on_item_placement_changed(ball_key: String, placement: Placement.Location) -> void:
	var detail := "ball=%s placement=%s" % [ball_key, Placement.Location.find_key(placement)]

	record("item_placement", detail)


func _on_shop_unlocked_changed(is_unlocked: bool) -> void:
	record("shop_unlocked", "unlocked=%s" % is_unlocked)


func _on_partner_recruit_available(partner: PartnerDefinition) -> void:
	record("partner_available", "partner=%s" % partner.key)


func _on_partner_recruited(partner_key: StringName) -> void:
	record("partner_recruited", "partner=%s" % partner_key)


func _on_save_cleared() -> void:
	record("save_cleared")


func _on_dog_errand_changed(errand: FetcherDog.Errand) -> void:
	record("dog_errand", "errand=%s" % FetcherDog.Errand.find_key(errand))


func _on_feeder_served(ball_key: String) -> void:
	record("feeder_served", "ball=%s" % ball_key)


func _on_feeder_broke() -> void:
	record("feeder_broke")


func _on_feeder_knob_turned(notch: int) -> void:
	record("feeder_knob", "notch=%d" % notch)


func _on_pickup_started(ball_key: String) -> void:
	record("drag_pickup", "ball=%s" % ball_key)


func _on_drop_completed(ball_key: String, release_position: Vector2) -> void:
	var detail := "ball=%s position=%.0f,%.0f" % [ball_key, release_position.x, release_position.y]

	record("drag_drop", detail)


func _on_shop_item_grabbed(item: ShopItem) -> void:
	record("shop_grab", "ball=%s price=%d" % [item.ball_definition.key, item.purchase_price()])


func _on_shop_item_dropped(item: ShopItem) -> void:
	record("shop_drop", "ball=%s" % item.ball_definition.key)


func _on_shop_item_refund_owed(item: ShopItem) -> void:
	record("shop_refund", "ball=%s" % item.ball_definition.key)


func _on_purchase_completed() -> void:
	record("shop_purchase")


func _describe_ball(ball: Ball) -> String:
	return (
		"ball=%s speed=%.0f %s multiplier=%.1f banked_soul=%.1f"
		% [
			_ball_name(ball),
			ball.pace.speed,
			_describe_motion(ball),
			ball.rally.soul_multiplier,
			ball.rally.accumulated_soul
		]
	)


func _describe_motion(ball: Ball) -> String:
	var velocity: Vector2 = ball.linear_velocity

	return "moving=%.0f angle=%.0f" % [velocity.length(), rad_to_deg(velocity.angle())]


func _ball_name(ball: Ball) -> String:
	return ball.ball_key if ball.ball_key != "" else "unkeyed"
