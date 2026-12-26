extends Node

signal shop_unlocked_changed(is_unlocked: bool)
signal partner_recruit_available(partner: PartnerDefinition)
signal partner_recruited(partner_key: StringName)

const _PARTNER_PATHS: Array[String] = [
	"res://resources/partners/martha.tres",
]

const _POST_SESSION_CONFIG: PostSessionConfig = preload("res://resources/post_session_config.tres")

## Loaded in _ready, not preloaded, because a preload is a parse-time cycle the web export rejects.
var partners_roster: Array[PartnerDefinition] = []


func _ready() -> void:
	for path in _PARTNER_PATHS:
		partners_roster.append(load(path))

	EconomyManager.soul_balance_changed.connect(_check_partner_unlocks.unbind(1))
	UpgradeManager.upgrade_level_changed.connect(_on_upgrade_level_changed)
	SaveManager.save_cleared.connect(grant_starting_balls)

	if SaveManager.is_new_save:
		grant_starting_balls()

	_earn_between_sessions()

	for partner in partners_roster:
		if partner.key in SaveManager.partners.unlocked_partners:
			continue

		if partner.key in SaveManager.partners.recruit_offered_partners:
			partner_recruit_available.emit.call_deferred(partner)


## Activates a new copy of each starting ball.
func grant_starting_balls() -> void:
	for item: BallDefinition in BallManager.items:
		if item.is_starting_ball:
			BallManager.activate(BallManager.take(item.key))


## Returns true once the shop upgrade is bought.
func is_shop_unlocked() -> bool:
	return SaveManager.unlocks.shop_unlocked


## Marks the shop bought and saves, doing nothing when it already is.
func unlock_shop() -> void:
	if SaveManager.unlocks.shop_unlocked:
		return

	SaveManager.unlocks.shop_unlocked = true
	SaveManager.save()

	shop_unlocked_changed.emit(true)


## Returns the roster entry for a key, or null when none matches.
func get_partner(partner_key: StringName) -> PartnerDefinition:
	for partner in partners_roster:
		if partner.key == partner_key:
			return partner

	return null


## True once the partner has been recruited.
func is_partner_unlocked(partner_key: StringName) -> bool:
	return partner_key in SaveManager.partners.unlocked_partners


## True while a recruited partner plays on the court.
func has_active_partner() -> bool:
	return is_partner_unlocked(SaveManager.partners.active_partner)


## True when the partner is unrecruited, the player has earned its threshold and holds its cost.
func can_recruit_partner(partner_key: StringName) -> bool:
	var partner: PartnerDefinition = get_partner(partner_key)

	if partner == null:
		return false

	return (
		not is_partner_unlocked(partner_key)
		and EconomyManager.get_total_soul_earned() >= partner.unlock_threshold
		and EconomyManager.get_soul_balance() >= partner.unlock_cost
	)


## Pays the partner's cost, makes them active and saves, returning whether it went through.
func recruit_partner(partner_key: StringName) -> bool:
	if not can_recruit_partner(partner_key):
		return false

	var partner: PartnerDefinition = get_partner(partner_key)
	EconomyManager.subtract_soul(partner.unlock_cost)
	SaveManager.partners.unlocked_partners.append(partner_key)
	SaveManager.partners.active_partner = partner_key
	SaveManager.save()

	partner_recruited.emit(partner_key)

	return true


func _earn_between_sessions() -> void:
	var session: SessionState = SaveManager.session

	if not session.autoplay_on or session.rallies.is_empty():
		return

	var seconds_closed: float = Time.get_unix_time_from_system() - session.saved_at
	var hits_left: int = SaveManager.records.personal_volley_best - session.volley_count
	var simulation: PostSessionSimulation = _make_post_session_simulation()
	var soul := 0

	for ball_key: String in session.rallies:
		if BallManager.get_level(ball_key) > 0:
			soul += simulation.play_out(_restore_rally(ball_key), seconds_closed, hits_left)

	EconomyManager.add_soul(soul)

	# Saving with nothing in play keeps the next launch from paying the same rallies again.
	session.clear()
	SaveManager.save()


func _make_post_session_simulation() -> PostSessionSimulation:
	return (
		PostSessionSimulation
		. new(
			_POST_SESSION_CONFIG,
			RandomNumberGenerator.new(),
			has_active_partner(),
			UpgradeManager.get_bonus(UpgradeManager.MULTIPLIER_CAP_KEY),
			UpgradeManager.get_bonus(UpgradeManager.CONSOLIDATION_AMOUNT_KEY),
		)
	)


func _restore_rally(ball_key: String) -> BallRally:
	var definition: BallDefinition = BallManager.get_item(ball_key)
	var stats: BaseBallStats = definition.stats
	var speed_tiers: SpeedTierTable = definition.speed_tiers

	var rally := (
		BallRally
		. new(
			stats if stats != null else GameRules.BASE,
			speed_tiers if speed_tiers != null else GameRules.SPEED_TIERS,
		)
	)

	rally.apply_save_dict(SaveManager.session.rallies[ball_key])

	return rally


func _on_upgrade_level_changed(upgrade_key: StringName, level: int) -> void:
	if upgrade_key == UpgradeManager.SHOP_KEY and level > 0:
		unlock_shop()


func _check_partner_unlocks() -> void:
	var newly_offered := false

	for partner in partners_roster:
		if partner.key in SaveManager.partners.unlocked_partners:
			continue

		if partner.key in SaveManager.partners.recruit_offered_partners:
			continue

		if EconomyManager.get_total_soul_earned() >= partner.unlock_threshold:
			SaveManager.partners.recruit_offered_partners.append(partner.key)
			newly_offered = true

			partner_recruit_available.emit(partner)

	if newly_offered:
		SaveManager.save()
