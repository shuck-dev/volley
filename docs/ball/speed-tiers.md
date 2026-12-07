# Ball Speed Tiers and Physics Ceiling

This page defines the world's hardest ball speed and the tier ladder that fits inside it. [Ball Speed Tier Progression](tier-progression.md) covers the framing and the payout that sit on top of the ladder.

## The physics ceiling

The world has one hardest speed, a fixed value that caps every ball's max speed. Two reasons set it:

- **Fun.** A crossing must outlast the receiver's move plus reaction, or the point is luck rather than skill. Past the hardest speed the ball outruns a human across the court.
- **Physics.** The physics runs in fixed steps, and a body that moves far enough in one step passes through a thin collider. The hardest speed keeps the ball from doing that.

No tier and no item or effect pushes a ball past the world's hardest speed.

## Tier structure

Speed progression is a ladder of tiers. Tier 0 is the base rally speed, and each tier above it is a higher band. A tier is a floor and a ceiling, each set as a share of the ball's max speed. The ball's max speed is its own max, capped at the world's hardest speed.

The top tier's ceiling is the ball's max speed, so a stronger ball's top tier reaches higher, up to the world's hardest speed. Each hit raises the ball's speed by a fixed step. The hits a tier takes equal its band width divided by the speed the ball gains per hit, so the wider top tier takes more hits than the lower ones.

Rally speed accumulates across paddle hits and persists through mid-rally grab-and-release. A grab-and-release in a tier lands in the same tier.

## Tier completion

When a hit would carry the ball's speed to its tier's ceiling, the tier completes instead: the ball drops to the next tier's floor and the rally continues. Each ball tracks its current tier, and its floor and ceiling follow from that tier. The speed bar shows the current tier's band.

The ball consolidates on every completion; [Ball Speed Tier Progression](tier-progression.md) covers the payout.

## The top tier

The top tier has nothing above it. Completing it drops the ball to the top tier's floor, and the ball climbs again. A miss ends the repeats.

## Reset behaviour

- **Miss:** the ball resets to Tier 0 and to the Tier 0 floor.
- **Tier completion:** the ball moves up one tier, or repeats the top tier (see [The top tier](#the-top-tier)), and its speed becomes that tier's floor. Speed does not carry across tiers; the drop is the reset beat.
