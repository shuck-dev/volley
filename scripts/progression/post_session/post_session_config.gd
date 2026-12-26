## Tunes how rallies play out while the game is closed.

class_name PostSessionConfig
extends Resource

## Chance of missing a ball at each speed tier, slowest first, from 0 to 1.
@export var miss_rates: Array[float] = [0.01, 0.03, 0.08]


## The miss chance at [param tier], with the last one listed covering every tier above it.
func miss_rate(tier: int) -> float:
	return miss_rates[mini(tier, miss_rates.size() - 1)]
