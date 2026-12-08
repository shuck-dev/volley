extends Node

signal shop_unlocked_changed(is_unlocked: bool)
signal partner_recruit_available(partner: PartnerDefinition)
signal partner_recruited(partner_key: StringName)

const _CONFIG_PATH := "res://resources/progression_config.tres"
const _PARTNER_PATHS: Array[String] = [
	"res://resources/partners/martha.tres",
]

## Populated in _ready via load() rather than a preload initializer, avoiding a parse-time cycle the web export can't tolerate.
var partners_roster: Array[PartnerDefinition] = []

var _config: ProgressionConfig


func _ready() -> void:
	for path in _PARTNER_PATHS:
		partners_roster.append(load(path))

	if _config == null:
		_config = load(_CONFIG_PATH)

	EconomyManager.soul_balance_changed.connect(_on_soul_balance_changed)
	SaveManager.save_cleared.connect(_force_shop_unlocked)
	SaveManager.save_cleared.connect(grant_starting_balls)

	_force_shop_unlocked()

	if SaveManager.is_new_save:
		grant_starting_balls()

	for partner in partners_roster:
		if partner.key in SaveManager.partners.unlocked_partners:
			continue

		if partner.key in SaveManager.partners.recruit_offered_partners:
			partner_recruit_available.emit.call_deferred(partner)


## Puts a copy of every starting ball on the court, as a new save begins.
func grant_starting_balls() -> void:
	for item: BallDefinition in BallManager.items:
		if item.is_starting_ball:
			BallManager.activate(BallManager.take(item.key))


## Shop unlock progression is disabled until progression is prioritised.
func _force_shop_unlocked() -> void:
	if SaveManager.unlocks.shop_unlocked:
		return

	SaveManager.unlocks.shop_unlocked = true

	shop_unlocked_changed.emit(true)


func get_config() -> ProgressionConfig:
	return _config


## Returns whether the shop has been unlocked.
func is_shop_unlocked() -> bool:
	return SaveManager.unlocks.shop_unlocked


func unlock_shop() -> void:
	if SaveManager.unlocks.shop_unlocked:
		return

	SaveManager.unlocks.shop_unlocked = true
	SaveManager.save()

	shop_unlocked_changed.emit(true)


func get_partner(partner_key: StringName) -> PartnerDefinition:
	for partner in partners_roster:
		if partner.key == partner_key:
			return partner

	return null


func is_partner_unlocked(partner_key: StringName) -> bool:
	return partner_key in SaveManager.partners.unlocked_partners


func can_recruit_partner(partner_key: StringName) -> bool:
	var partner: PartnerDefinition = get_partner(partner_key)

	if partner == null:
		return false

	return (
		not is_partner_unlocked(partner_key)
		and EconomyManager.get_total_soul_earned() >= partner.unlock_threshold
		and EconomyManager.get_soul_balance() >= partner.unlock_cost
	)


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


func _on_soul_balance_changed(_balance: int) -> void:
	_check_shop_unlock()
	_check_partner_unlocks()


func _check_shop_unlock() -> void:
	if SaveManager.unlocks.shop_unlocked:
		return

	if EconomyManager.get_total_soul_earned() >= _config.shop_unlock_threshold:
		SaveManager.unlocks.shop_unlocked = true
		SaveManager.save()

		shop_unlocked_changed.emit(true)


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
