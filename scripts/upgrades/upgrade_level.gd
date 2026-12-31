## One level of an upgrade.

class_name UpgradeLevel
extends Resource

## Soul this level costs.
@export var cost: int

## Running total through this level, in the stat's own units.
@export var total_bonus: float

## The icon the card shows while this level is the highest owned, empty for the card's own.
@export_file("*.png") var icon_uid: String
