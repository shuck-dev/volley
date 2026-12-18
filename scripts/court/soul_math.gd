class_name SoulMath
extends RefCounted

## The maximum number of motes soul can be split into.
const MOTE_CAP := 250

## The factor between neighbouring mote values.
const DENOMINATION_STEP := 10

## Colour for each denomination, smallest first.
const DENOMINATION_COLOURS: Array[Color] = [
	Color(1.0, 1.0, 1.0),  # White for 1 soul.
	Color(0.45, 0.75, 1.0),  # Sky blue for 10.
	Color(0.6, 0.2, 0.9),  # Purple for 100.
	Color(1.0, 0.65, 0.15),  # Amber for 1,000 and up.
]


## Breaks payout into motes of two neighbouring denominations, plus one odd mote for any leftover.
static func split(payout: int) -> Array[int]:
	if payout <= 0:
		return []

	var small: int = _small_denomination(payout)
	var large: int = _large_denomination(small)

	var excess: int = payout - small * MOTE_CAP
	var large_count: int = 0

	if excess > 0:
		large_count = ceili(float(excess) / float(large - small))
		large_count = mini(large_count, floori(float(payout) / float(large)))

	var remainder: int = payout - large_count * large
	var whole_smalls: int = floori(float(remainder) / float(small))
	var small_count: int = mini(whole_smalls, MOTE_CAP - large_count)

	var parts: Array[int] = []

	for _index in large_count:
		parts.append(large)

	for _index in small_count:
		parts.append(small)

	var shortfall: int = remainder - small_count * small

	if shortfall > 0:
		parts.append(shortfall)

	return parts


## The colour of the largest denomination an amount of soul covers.
static func colour_for(soul: int) -> Color:
	var rung := 0
	var denomination := 1

	while denomination * DENOMINATION_STEP <= soul:
		denomination *= DENOMINATION_STEP
		rung += 1

	return DENOMINATION_COLOURS[mini(rung, DENOMINATION_COLOURS.size() - 1)]


static func _large_denomination(denomination: int) -> int:
	return denomination * DENOMINATION_STEP


static func _small_denomination(payout: int) -> int:
	var small := 1

	while payout > small * MOTE_CAP * DENOMINATION_STEP:
		small *= DENOMINATION_STEP

	return small
