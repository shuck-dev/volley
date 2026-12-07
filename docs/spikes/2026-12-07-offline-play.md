# Offline Play

## TL;DR

Closing the game should not cost progress. Between sessions, soul accumulates at the rate autoplay's own misses predict. The player's personal best caps how long a rally can run. The feeder and the dog extend how long the rate lasts. Without autoplay, post-session time earns nothing. The soul gathers in a pool with an upgradeable cap. After a notification, the player collects it from Sam.

## Problem

The game earns nothing while it is closed. A player who closes it loses the soul their automation would have earned. The game therefore ties the player to keeping it open.

## Answer

### Terms

| Term | Meaning |
|---|---|
| Session | The game running, from launch to its last save. |
| Post-session time | The time from a session's last save to the next launch. A running game that draws no frame for more than 30 seconds also counts as post-session time. |
| Soul balance | The soul the player holds to spend. |
| Personal best | The player's longest rally, in hits. |
| Tier | A speed band of the rally's climb, as on the [Soul](../soul/INDEX.md) page. |
| Miss rate | For one tier, the autoplay misses divided by the autoplay hits, over the last 200 autoplay hits in that tier. |
| Expected rally | The rally autoplay is expected to run, built from the miss rates. |
| Post-session rate | The soul per minute that expected rallies earn. |
| Pool | The soul earned in post-session time that the player has not yet collected. |
| Soul cap | The most soul the pool holds. |

### Autoplay is required

If the player does not own autoplay, then post-session time earns nothing. A rally live when the game closes earns nothing after the close.

### The miss rate

While autoplay runs in a session, the game records each autoplay hit and miss by tier. A tier's miss rate uses its last 200 autoplay hits. Until a tier has 200 autoplay hits, the game uses that tier's default miss rate.

### The post-session rate

The expected rally climbs through the tiers in order. In each tier, the miss rate sets the chance that the rally ends there. The expected rally never runs past the personal best.

The expected rally earns the soul a live rally of the same length earns with the current ball. Its time is its hits at the current ball's speed, plus the feeder's serve time. The post-session rate is that soul divided by that time.

### Automation

The player's automation sets how long the post-session rate runs.

| Automation owned | The post-session rate runs for |
|---|---|
| None | No time. Post-session time earns nothing. |
| Autoplay | One expected rally. |
| Autoplay and feeder | One expected rally, plus one per ball loaded in the feeder. Each expected rally spends one loaded ball. |
| Autoplay, feeder and dog | All of post-session time, until the pool holds the soul cap. The dog returns each missed ball to the feeder. |

If the player owns no dog, then each expected rally leaves its missed ball on the floor.

### Post-session time

When the game launches, post-session time runs from the last save to the launch. The game saves every 10 seconds.

If a running game draws no frame for more than 30 seconds, then that gap counts as post-session time. Live play earns nothing for the gap.

If the clock reads earlier than the last save, then post-session time is zero.

### The pool

Soul earned in post-session time goes into the pool. While the pool holds the soul cap, post-session time earns nothing. When the player collects the pool, the pool empties into the soul balance.

Live play pays into the soul balance directly, with no cap.

### Coming back

When a session starts after post-session time, a notification in the UI bar style appears. It reports the soul in the pool and the balls left in the feeder.

While the player hovers Sam, Sam's card shows the soul in the pool against the soul cap.

When the player collects the pool, its soul flies to the soul balance as a burst of motes.

### Upgrades

Starting values are for tuning. The 30-second gap, the 200-hit window and the default miss rates are among them.

| Upgrade | Effect | Starts at | Each level |
|---|---|---|---|
| Soul cap | Raises the soul cap. | One hour at the post-session rate | Adds one hour at the post-session rate |

## Why

Autoplay is what runs between sessions. Its own misses therefore measure how well it plays. Any upgrade that makes autoplay miss less raises the post-session rate with it. No separate upgrade is needed.

The miss rate averages the last 200 hits in each tier. One lucky or unlucky session cannot set it.

The personal best caps the expected rally. A post-session rally never beats a rally the player has played.

Post-session time earns about what an open game on autoplay earns. Closing the game therefore costs no progress. The game needs no check on whether the player is watching.

Post-session time counts from the last save. A crash or a closed browser tab therefore loses at most 10 seconds of it. A sleeping laptop draws no frames. The 30-second rule pays that gap as post-session time instead of losing it.

The pool stops filling at the soul cap until the player collects it. Relaunching or moving the clock ahead therefore cannot refill it. The game has no trusted clock. The soul cap is therefore the only bound on a clock moved ahead.

Without the dog, the feeder empties after its loaded balls. Post-session earning then stops before the pool holds the soul cap. With the dog, it continues until the pool holds the soul cap. The soul cap upgrade matters from the dog onward.

## Alternatives

A fixed share of the personal best pays every rally the same length. That length is a chosen number, not a measure of how autoplay plays.

The first idle plan set a time cap of eight hours. A time cap pays more soul as the post-session rate grows. The soul cap stays a fixed amount the player raises.

A rate measured from the last autoplay session alone lets one short lucky session set it.

## Open Questions

- How the UI bar notification looks, once it is built.
- Which action collects the pool.
- How long the feeder's serve time is, which the feed rate upgrade sets.
- What each tier's default miss rate is before autoplay has 200 hits there.
