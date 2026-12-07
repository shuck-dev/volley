# Ball Speed Tier Progression

Where [Ball Speed Tiers and Physics Ceiling](speed-tiers.md) owns the physics ceiling and the tier math, this page owns the game-design side: why tiers exist at all, what the player earns when the ball crosses a tier's ceiling, and what a tier climb feels like from inside a rally.

## Why tiers exist

A linear speed ramp gives the player no landmarks. The ball gets faster and the number on a bar goes up; nothing along the way acknowledges the work the rally is doing. Tiers break the ramp into distinct beats so the climb has shape (the count is tunable). Each tier is a short stretch of rally with a recognisable entry speed and a handover to the next tier. A tier takes a handful of hits to climb, and the top tier takes more hits than the lower ones.

Crossing a tier's ceiling registers as a payout. The consolidation below is the mechanism that registers it.

## Soul multiplier

Each ball carries a separate soul multiplier. Each hit gathers soul into the ball equal to its multiplier, and each consolidation raises the multiplier, so later hits gather more. A miss resets that ball's multiplier; balls that did not miss keep the multiplier they have built. Two balls on the court have two independent multiplier tracks.

## Consolidation

One rule covers every tier crossing, the top tier's included:

1. The ball raises its soul multiplier.
2. The ball releases the soul it has gathered, scaled by its consolidation multiplier, as a burst.
3. The ball clears its gathered soul.
4. The ball drops to the floor of the next tier, or to the top tier's floor if it crossed the top tier's ceiling.

A short shake and a burst of stars on the ball mark the crossing, and the soul burst follows after a short delay.

A miss discards the soul the ball has gathered and resets its soul multiplier and its tier.

The payout is tuned for first playtest, not for shipped balance. A shop voucher and an item-unlock signal are viable alternatives for a later pass; they become extra rewards on a crossing without replacing the soul burst.

Tone constraints: no banners, no floating text, no venue-rule violations. Rewards are a sound, a light, a trail, a soul deposit, or an unlock signal the player will see next time they visit the shop. Quiet and diegetic.

## What a tier climb feels like

A single tier climb is a sustained stretch of rally. The speed bar fills inside its current band, the audio wash climbs, and the paddle starts to feel like it matters a little more on each return. At the top of the band the consolidation fires, the ball drops to the next tier's floor, and the climb starts again from a new base.

Across a full run the player's felt arc is: the first tier is the warm-up, the middle tiers are the acknowledgement, and the top tier is the commitment, repeated for as long as the rally lives. A miss anywhere in that arc drops back to the first tier; the next rally starts the climb over, which is a feature of the loop. The work of the run is producing consolidations, and the shop loop is where those rewards get spent.

## Open questions

- Every crossing pays by the same rule, the first tier's included. If playtest shows early payouts feel too frequent or too small, the early crossings can change without changing the rule for the rest.
- Tier count and band widths are tuning. Playtest decides whether the climbs want to run longer.
