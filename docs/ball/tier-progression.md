# Ball Speed Tier Progression

Design companion to SH-88. Where [20 Ball Speed Tiers and Physics Ceiling](speed-tiers.md) owns the physics ceiling, tier math, and item stat interactions, this doc owns the game-design side: why tiers exist at all, what the player earns when they reach the top of one, and what a tier climb feels like from inside a rally.

## Why tiers exist

A linear speed ramp gives the player no landmarks. The ball gets faster and the number on a bar goes up; nothing along the way acknowledges the work the rally is doing. Tiers break the ramp into distinct beats so the climb has shape (three tiers to start, tunable). Each tier is a short stretch of rally with a recognisable entry speed, a structured middle, and a handover to the next tier. On the current court the bands are tight (about ten hits a tier); a wider court raises the speed ceiling and lets the climbs run longer.

Reaching the top of a tier registers as an event. The companion reward ladder below is the mechanism that registers it.

## Soul multiplier

Each ball carries its own soul multiplier. The multiplier starts at 1 on that ball, and each consolidation the players complete with it calls `ball.increment_soul_multiplier`, stepping the rate at which the ball banks soul. A miss resets that ball's multiplier to 1; non-current balls retain whatever multiplier they have built. Two balls on the court means two independent multiplier tracks.

## Reward ladder

Rewards fire on `on_tier_completed`. They are tuned for first playtest, not for shipped balance. The ladder reads off the tier table, so it stretches or shrinks with the tier count; below is the three-tier starting shape, where the top tier is Tier 2 and completing it repeats the top band.

- **Tier 0 completion** (entering Tier 1). Baseline rally state. No reward fires. The band shift is its own felt beat: the ball arrives in the next register, audio brightens a step, the trail gets a little longer. The rally counter ticks in its normal rhythm.
- **Tier 1 completion** (entering Tier 2). A bigger audio beat and a sparkle off the ball at the moment of the transition. A soul tick lands on the next paddle hit, and the rally counter flourishes a single beat bigger than its usual tick. A brief aura reads through the next few hits.
- **Top-tier completion** (the top band repeats). Each crossing of the top tier's ceiling pays out the consolidation, drops the ball to the top tier's floor and lets the climb run again. The repeat has no cap other than a miss. A shop voucher and an item-unlock signal are viable alternatives for a later pass; they become extra `on_tier_completed` reward handlers without replacing the soul reward.

All rewards are opt-in for items; an item effect bound to `on_tier_completed` with a tier filter can add to these without replacing them.

Tone constraints: no banners, no floating text, no venue-rule violations. Rewards are a sound, a light, a trail, a soul deposit, or an unlock signal the player will see next time they visit the shop. Quiet and diegetic.

## What a tier climb feels like

A single tier climb is a sustained stretch of rally. The speed bar fills inside its current band, the audio wash climbs, and the paddle starts to feel like it matters a little more on each return. At the top of the band the tier reward fires (see ladder above), the band resets to the next tier's floor, and the climb starts again from a new base. Completing the top tier repeats it: the ball drops to the top tier's floor and climbs again, and each crossing pays. The repeat continues until a miss ends the rally.

Across a full run the player's felt arc is: Tier 0 is the warm-up, Tier 1 is the acknowledgement, and the top tier is the commitment, repeated for as long as the rally lives. A miss anywhere in that arc drops back to Tier 0; the next rally starts the climb over, which is a feature of the loop. The work of the run is producing consolidations, and the shop loop is where those rewards get spent.

## Open questions

- Tier 0 completion is currently rewardless. If playtest shows Tier 1 entry feels abrupt, a very small fiction-only beat (a single sparkle, no soul) can fill the gap without changing the ladder's economy.
- Tier count and band widths. Three to start; whether the climbs want to run longer is a court-width question (a wider court raises the ceiling and stretches the bands) more than a tier-count one.
