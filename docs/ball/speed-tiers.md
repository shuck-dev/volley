# Ball Speed Tiers and Physics Ceiling

This page defines the world's hardest ball speed, the tier math on top of it, and how the ball-speed items interact with the tier stack instead of raising a single linear ceiling.

[Ball Speed Tier Progression](tier-progression.md) covers the narrative framing and the reward ladder that sit on top of this ceiling.

## Goal

The speed model was linear: a base speed, an increase per hit, and a ceiling above the base. A miss reset the ball to the base. Court Lines raised the ceiling, Cadence raised it further when the ball reached it, and Wrist Brace raised the increase per hit. With enough stacking, long rallies pushed the ball arbitrarily fast and the ceiling became a soft curiosity rather than a goal.

This page owns:

1. A hard speed the physics can promise to handle at 60 ticks per second.
2. Tier math that fits inside that ceiling and gives items somewhere to stack without sliding it sideways.
3. A rewrite of the speed-shaping items against the tier ladder.

The progression page owns the narrative framing of the tiers, what each tier completion rewards, and the felt experience of climbing.

## The physics ceiling

The 2D physics runs at 60 ticks per second. At discrete-step integration the ball can tunnel through thin colliders if per-tick travel exceeds the contact depth of what it is trying to hit. The three failure modes, in order of how quickly they bite, are: paddle face (closing speed of ball and paddle has to stay under the paddle's hit-axis thickness plus ball radius), paddle edge on a shrunk paddle, and walls.

The world has one hardest speed, the top speed any ball reaches. Two constraints bound it, and the lower one wins:

- **Fun.** A crossing must outlast the receiver's move plus reaction, or the point is luck rather than skill. On the current court (600px paddle to paddle, miss-zone reach about 330px, paddle travel 560px/s) the fair-crossing floor is roughly 0.8s, which puts the fun ceiling near 750px/s. Past that the ball outruns a human across the court. This ceiling scales with crossing distance, so it derives from court width (see [Court width](#court-width)), not a fixed number.
- **Physics.** At 60 ticks per second a discrete-step body tunnels through a collider once per-tick travel exceeds the collider's contact depth plus the ball diameter. This sets a hard floor under the fun ceiling. It is not fixed by the art: a paddle's collision face can be authored thicker than its sprite, which raises the tunnelling ceiling with no visible change (at a small phantom-bounce cost on shrunk paddles). So the collision face is a dial, sized to keep whatever the fun ceiling asks for tunnel-safe.

First-pass value: the world's hardest speed is 720px/s at the default court width. At 720 the ball travels 12px per tick, already inside the thinnest current paddle face (14.4) plus ball diameter (14.4), so no thickening is needed yet; it is the lever for a wider court or higher ceiling later.

**No stacked item, no effect outcome, no debug cheat may push the ball above the world's hardest speed.** This is a physics guarantee, not a balance number.

### The physics tick is the other dial

The tunnelling budget is the contact depth times the tick rate, so the tick is a linear multiplier on the physics floor: doubling it doubles the speed the physics can carry, with none of the phantom-bounce cost the collision-face dial has. This game's per-tick cost is small (a 2D ball, two paddles, an effect processor, and a handful of cheap controllers), so raising the tick is cheap here. The catch is feel: speeds and timings tuned against 60 ticks per second (the arc acceleration, AI cadence, the english coefficient sampled from per-tick paddle velocity) want re-tuning once after the change. Because that re-tune is one-time and the ladder is still being tuned, the tick is best raised before the tier numbers settle. Raising it to 120 doubles the headroom and matches common high-refresh displays; past that the fun ceiling caps speed well before the physics floor does. Tracked separately as its own ticket.

## Tier math

Rally speed accumulates across paddle hits and persists through mid-rally grab-and-release. Speed resets only on a miss. Tiers compose with that: a grab-and-release at Tier 2 lands at Tier 2, and a miss is the only thing that takes the rally back to Tier 0.

Speed progression is a ladder of tiers. Each tier has its own floor and ceiling; reaching a ceiling counts as completing the tier and drops the ball to the floor of the next tier. The reward that comes with it is owned by the progression page.

### Tier structure

The ladder has three tiers (tunable; the count can change). Tier 0 is the base rally speed; each subsequent tier steps up to a progressively higher band. The top tier's ceiling is the ball's own max speed, which depends on the ball and its upgrades and is generally below the world's hardest speed. Tier 0's floor and width match the base ball's numbers, so starting a run feels the same as before tiers.

First-pass bands for the base ball at the default court (px/s): Tier 0 floor 225, ceiling ~390; Tier 1 floor ~340, ceiling ~520; Tier 2 (top) floor ~470, ceiling ~620 (the base ball's max). A stronger ball's top-tier ceiling sits higher, closer to the world's hardest speed. Tier bounds are fractions of the world's hardest speed rather than frozen px/s, so widening the court rescales the whole ladder without hand-editing entries.

No tier, item or effect can promote the ball past the world's hardest speed.

### Tier completion

When the ball crosses a tier's ceiling, the tier completes, the ball drops to the new tier's floor, and the rally continues. Items can react to the completion and scale their response to the tier that completed. The first time a ball reaches a given tier, the completion also upgrades the ball. See [The top tier](#the-top-tier) for the top tier's crossings.

### The top tier

Completing a non-top tier hands off to the next band. The top tier has nothing above it. Completing the top tier fires the event again at each crossing: the ball drops to the top tier's floor and climbs again. The top tier's ceiling is the ball's max speed. A miss ends the repeats.

### Reset behaviour

- **Miss** resets the tier to 0 and the speed to the Tier 0 floor.
- **Tier completion** moves the ball up one tier and sets its speed to the new tier's floor. Current speed does not carry across tiers; the drop is the reset beat.
- **Half-streak items** (Cadence's halve-on-miss outcome) still halve the volley count on a miss. They now also set the tier to half the current tier, rounded down, and the speed to the floor of that tier, so halving is proportional across the ladder.

### Tier-aware ball state

Each ball tracks its current tier, and its floor and ceiling follow from that tier. Each tier entry carries a floor, a ceiling, a max range and a reward. A tier's max range is the per-tier form of the flat max range every ball had before tiers, and Tier 0 holds the original value, so the base-stats tuning keeps its meaning. A hit raises speed against the current tier's ceiling instead of the ball's max.

The speed bar shows the current tier's band instead of the global minimum and maximum.

## Items under the tier model

The four items that shape ball speed keep their fantasy. Each stops trying to slide a single linear ceiling and starts interacting with the tier stack.

### Court Lines

Before tiers: a flat per-level addition to the max range.

Now: **widens tiers** without raising their ceilings. Each level lifts the floors of the tiers above Tier 0 by a small amount, so bands start higher but still end at the same fixed ceilings and climbs take fewer hits. The flavour ("the ceiling keeps moving") shifts to "the start line keeps moving", which reads cleaner.

### Training Ball

Before tiers: a flat per-level addition to the base speed.

Now: unchanged in shape. Training Ball raises the Tier 0 floor only; it does not affect higher tiers. Base serves come in faster and Tier 0 finishes quicker, but the item stops colliding with the tier structure above. "Already moving" still fits.

### Wrist Brace

Before tiers: a per-level addition to the increase per hit, with a percentage penalty to paddle size.

Now: unchanged. Wrist Brace compresses every tier's hits-to-climb and trades paddle size for ramp speed. It is the "do the climb faster" item; layering it under a tier model is exactly what we want.

### Interactions at the extremes

- Full speed stack (Court Lines + Training Ball + Wrist Brace at cap): Tier 0 starts higher, climbs compress, ceilings hold. The top tier is reachable inside a short rally. This is the new power fantasy. Without tiers, the same stack sends speed arbitrarily high and breaks the paddle.
- Training Ball alone: Tier 0 compression only. Stops interacting with the tier ladder above Tier 0, which is what "early-game smoothing" items should do.

## Court width

The court's crossing distance sets the fun ceiling, so court width is a tunable rather than a baked scene layout. It is the full paddle-to-paddle span. It has one consumer, the derivation of the world's hardest speed. Spawns, miss zones and walls sit at authored positions in the scene and do not derive from it.

The world's hardest speed and the tier bounds derive from court width: the hardest speed is the court width divided by the fair crossing time (about 0.8s). At the default 600 this reproduces the 720 ceiling. Widen the court and the fair ceiling rises with the crossing; past about 860px/s the collision-face dial (above) is what keeps it tunnel-safe.

## Open questions

- Whether continuous collision detection is needed to carry speed past the discrete-step ceiling, and its per-body cost on the web export. Needs a frame-budget measurement in the prototype before committing to it.
- Do Partners care about tier? Martha's current numbers do not touch speed, but a future Partner could want to react to a tier crossing. The item system should accept it without special casing.

## Acceptance criteria mapping

- World's hardest speed identified and named. It is set by the lower of the fun ceiling (court crossing) and the physics floor (60 ticks per second tunnelling against the collision face), and derives from court width.
- Continuous collision detection evaluated as a pressure valve available if the ceiling proves too tight in play.
- Tier progression designed. Three tiers (tunable); hits-per-climb falls out of the base increase per hit and each tier's max range.
- Reset behaviour defined. A miss drops to the Tier 0 floor. Tier completion moves to the next tier's floor.
- Existing-item interactions documented. Court Lines and Training Ball re-expressed against the tier stack; Wrist Brace unchanged; Cadence deferred.
- Narrative framing and reward ladder live in [Ball Speed Tier Progression](tier-progression.md).
