# Soul

Soul is the pre-break currency the players gather and spend.

## Gathering

- The players imbue soul into the ball by volleying: each hit gathers soul equal to the ball's soul multiplier, and each hit speeds the ball up.

## The cycle

- The climb runs through tiers. Each tier is a speed band between a floor and a ceiling, each set as a share of the ball's max speed.
- Each ball has its own max speed, the top of its climb. A stronger ball reaches a higher max, up to the world's hardest speed, the hard physics limit; nothing exceeds that. The top tier's ceiling is the ball's max speed.
- When the ball crosses a tier's ceiling, it consolidates: the ball raises its soul multiplier, releases the soul it has gathered as a burst, and drops to the next tier's floor. The ball's consolidation multiplier scales the burst.
- The top tier has no tier above it. Crossing its ceiling consolidates again and drops the ball to the top tier's floor, so the climb repeats until a miss.
- A miss discards the soul the ball has gathered and resets its soul multiplier and its tier.

The tier count and band speeds are tuning, not fixed; see [Ball Speed Tiers](../ball/speed-tiers.md) and [Tier Progression](../ball/tier-progression.md).

## Levitation

- The players levitate by channelling soul; ball levitation has a range, at the end the ball arcs back downwards.
- Levitation height banks by time aloft and is cumulative.

## Release

- Items let the player turn channelled soul into a payoff rather than only banking it: bursts, shed beads, chained rewards, multipliers.
