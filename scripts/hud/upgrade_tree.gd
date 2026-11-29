class_name UpgradeTree
extends Control

## Vertical distance between the top of one tier of cards and the next.
@export var tier_spacing := 150.0

## Horizontal gap between neighbouring cards in a tier.
@export var card_gap := 40.0

@export var line_color := Color(1.0, 1.0, 1.0, 0.6)
@export var line_width := 3.0


func _ready() -> void:
	resized.connect(arrange)

	for card in _cards_by_key().values():
		card.sort_children.connect(queue_redraw)

	arrange.call_deferred()


func _draw() -> void:
	var cards_by_key := _cards_by_key()

	for card in cards_by_key.values():
		var required: StringName = card.upgrade.required_upgrade

		if not cards_by_key.has(required):
			continue

		var parent_card: UpgradeCard = cards_by_key[required]
		var parent_rect := parent_card.get_node_rect()
		var child_rect: Rect2 = card.get_node_rect()
		var from := parent_card.position + Vector2(parent_rect.get_center().x, parent_rect.end.y)
		var to: Vector2 = card.position + Vector2(child_rect.get_center().x, child_rect.position.y)

		draw_line(from, to, line_color, line_width, true)


func arrange() -> void:
	var tiers := _cards_by_tier()

	for tier_index in tiers.size():
		_place_tier(tiers[tier_index], tier_index * tier_spacing)

	queue_redraw()


func _place_tier(cards: Array[UpgradeCard], top: float) -> void:
	for card in cards:
		card.size = card.get_combined_minimum_size()

	var total_width := -card_gap

	for card in cards:
		total_width += card.size.x + card_gap

	var left := (size.x - total_width) / 2.0

	for card in cards:
		card.position = Vector2(left, top)
		left += card.size.x + card_gap


func _cards_by_tier() -> Array[Array]:
	var cards_by_key := _cards_by_key()
	var tiers: Array[Array] = []

	for card in cards_by_key.values():
		var tier := _tier_of(card.upgrade, cards_by_key)

		while tiers.size() <= tier:
			var empty_tier: Array[UpgradeCard] = []
			tiers.append(empty_tier)

		tiers[tier].append(card)

	return tiers


func _tier_of(upgrade: UpgradeDefinition, cards_by_key: Dictionary[StringName, UpgradeCard]) -> int:
	var tier := 0
	var required := upgrade.required_upgrade

	while cards_by_key.has(required):
		tier += 1
		required = cards_by_key[required].upgrade.required_upgrade

	return tier


func _cards_by_key() -> Dictionary[StringName, UpgradeCard]:
	var cards_by_key: Dictionary[StringName, UpgradeCard] = {}

	for child in get_children():
		if child is UpgradeCard:
			cards_by_key[child.upgrade.key] = child

	return cards_by_key
