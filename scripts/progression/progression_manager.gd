extends Node

## Handles the shop unlock, partners, starting balls and pay for time closed.

signal shop_unlocked_changed(is_unlocked: bool)
signal partner_recruit_available(partner: PartnerDefinition)
signal partner_recruited(partner_key: StringName)

const _PARTNER_PATHS: Array[String] = [
	"res://resources/partners/martha.tres",
]

## Loaded in _ready, not preloaded, because a preload is a parse-time cycle the web export rejects.
var partners_roster: Array[PartnerDefinition] = []

## Soul paid at this launch for the time the game was closed, zero when none was.
var soul_earned_while_closed := 0


func _ready() -> void:
	for path in _PARTNER_PATHS:
		partners_roster.append(load(path))

	EconomyManager.soul_balance_changed.connect(_check_partner_unlocks.unbind(1))
	UpgradeManager.upgrade_level_changed.connect(_on_upgrade_level_changed)
	SaveManager.save_cleared.connect(_on_save_cleared)

	if SaveManager.is_new_save:
		grant_starting_balls()

	pay_for_time_closed()


## Pays the player for the time since the last save and keeps the soul paid for the interface.
func pay_for_time_closed() -> void:
	soul_earned_while_closed = PostSessionRewards.pay()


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


## Returns the partners offered to the player and not yet recruited.
func get_open_recruit_offers() -> Array[PartnerDefinition]:
	return partners_roster.filter(
		func(partner: PartnerDefinition) -> bool:
			return (
				partner.key in SaveManager.partners.recruit_offered_partners
				and not is_partner_unlocked(partner.key)
			)
	)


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


func _on_save_cleared() -> void:
	soul_earned_while_closed = 0

	grant_starting_balls()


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
