# Offline Play

## TL;DR

Closing the game should not cost progress. Between sessions, soul keeps accumulating at a rate predicted from [Sam's](../characters/protagonist.md) misses under [autoplay](2026-12-06-automation-loop.md). That rate never assumes a rally longer than the player's personal best. With autoplay alone, that rate holds for one rally. The [feeder and the dog](2026-12-06-automation-loop.md) complete the loop. Together, they keep Sam rallying between sessions. Without autoplay, nothing accumulates. The soul gathers in a pool with an upgradeable cap. That pool waits on Sam until the player collects it. Meanwhile, each new session opens with a notification of the pool's total.

## Problem

Between sessions, the player earns nothing. They lose all the soul [Sam](../characters/protagonist.md) could have gathered under [autoplay](2026-12-06-automation-loop.md) in that time. That loss ties the player to keeping the game open.

## Answer

### Post-session time

Post-session time lasts as long as the game stays closed. A session is one run of the game. Post-session time starts at a session's last save and ends at the next launch. The game saves every 10 seconds.

If a running game draws no frame for more than 30 seconds, then that gap counts as post-session time. The same rules apply. Autoplay is required. The soul goes into the pool. Live play earns nothing for the gap.

### Autoplay is required

If the player does not own [autoplay](2026-12-06-automation-loop.md), then post-session time earns nothing. A rally live when the game closes earns nothing after the close.

### Automation

Autoplay, the [feeder](2026-12-06-automation-loop.md) and the [dog](2026-12-06-automation-loop.md) each complete more of the loop. The post-session rate is the soul earned per minute between sessions. The table gives how long that rate runs with each. An expected rally is the rally [Sam](../characters/protagonist.md) would most likely play. Its soul waits in the pool, which holds up to the soul cap.

| Automation owned | The post-session rate runs for |
|---|---|
| None | No time. Post-session time earns nothing. |
| Autoplay | One expected rally. |
| Autoplay and feeder | One expected rally, plus one per ball loaded in the feeder. Each expected rally spends one loaded ball. |
| Autoplay, feeder and dog | All of post-session time, until the pool holds the soul cap. The dog returns each missed ball to the feeder. |

If the player owns no dog, then each expected rally leaves its missed ball on the floor.

### The post-session rate

The expected rally climbs through the current ball's [tiers](../soul/INDEX.md) in order, then its final consolidation window. In each tier, the miss rate sets the chance that the rally ends there. The personal best is the player's longest rally. A rally that reaches it ends there.

A rally of a given length earns the soul a live rally of that length earns with the current ball. Its time is its hits at the current ball's speed, plus the feeder's serve time. With the dog, its time also includes the dog's return trip. The expected soul and the expected time each average over every point where the rally can end.

### The miss rate

A tier's miss rate is how often Sam misses there under autoplay. While Sam plays a rally under autoplay from serve to miss, the game records each hit and the miss by ball and tier. A rally the player touches does not count. Until a tier has 200 recorded hits, its default miss rate fills the missing hits. Each real hit replaces one default hit.

### The pool

Soul earned in post-session time goes into the pool. While the pool holds the soul cap, post-session time earns nothing. The pool pays out only when the player collects it. The soul balance is the soul the player holds to spend. When the player collects the pool, the pool empties into it. If the pool is empty, collecting does nothing.

Live play pays into the soul balance directly, with no cap.

### Coming back

When a session starts after post-session time, a notification in the UI bar style appears. It reports the soul in the pool and the balls left in the feeder.

While the player hovers Sam, Sam's card shows the soul in the pool against the soul cap.

When the player collects the pool, its soul flies to the soul balance as a burst of motes.

### Upgrades

Starting values are for tuning. The 30-second gap, the 200-hit window and the default miss rates are among them.

| Upgrade | Effect | Starts at | Each level |
|---|---|---|---|
| Soul cap | Raises the soul cap. | A fixed amount of soul | Adds a fixed amount of soul |

### Clock changes

The save records the latest clock time the game has read. If a launch reads an earlier time, then the clock was moved forward before. Post-session time earns nothing until the clock passes the recorded time. The goblin also antagonises the player for it. The [goblin spike](https://github.com/shuck-dev/volley/issues/1417) decides how.

## Why

Between sessions, [Sam](../characters/protagonist.md) plays under [autoplay](2026-12-06-automation-loop.md). Sam's misses there measure how well Sam returns the ball. Any upgrade that makes Sam miss less under autoplay raises the post-session rate with it. No separate upgrade is needed.

The miss rate averages the last 200 hits in each tier. One lucky or unlucky session cannot set it. Default hits fill a tier Sam rarely reaches under autoplay. Real hits replace them as they come. Keying the stats by ball means a player cannot record them with an easy ball and then switch. Counting only rallies played under autoplay from serve to miss stops the player from recording only the easy stretches.

The personal best caps the expected rally. A post-session rally never beats a rally the player has played. Soul grows faster than rally length. The rate averages soul over every ending, not the soul of an average-length rally.

Post-session time earns about what an open game on autoplay earns. Closing the game costs no progress. The game needs no check on whether the player is watching.

Post-session time counts from the last save. A crash or a closed browser tab loses at most 10 seconds of it. A sleeping laptop draws no frames. The 30-second rule pays that gap as post-session time instead of losing it.

The pool stops filling at the soul cap until the player collects it. Relaunching cannot refill it. The game has no trusted clock. A forward move looks like a real absence. Most players who move the clock forward set it back afterwards. That return reads earlier than the recorded time. The borrowed time earns nothing until the real clock catches up. The goblin turns the catch into play instead of a silent penalty.

Without the dog, the feeder empties after its loaded balls. Post-session earning stops before the pool holds the soul cap. With the dog, it continues until the pool holds the soul cap. The soul cap upgrade matters from the dog onward.

## Alternatives

A fixed share of the personal best pays every rally the same length. That length is a chosen number, not a measure of how Sam plays under autoplay.

The first idle plan set a time cap of eight hours. A time cap pays more soul as the post-session rate grows. The soul cap stays a fixed amount the player raises.

A rate measured from the last autoplay session alone lets one short lucky session set it.

## Open Questions

- How the UI bar notification looks, once it is built.
- Which action collects the pool.
- How long the feeder's serve time is, which the feed rate upgrade sets.
- What each tier's default miss rate is before Sam has 200 hits there under autoplay.
- The soul cap's starting amount and how much each level adds.

## Terms

| Term | Meaning |
|---|---|
| Session | The game running, from launch to its last save. |
| Post-session time | The time from a session's last save to the next launch. A running game that draws no frame for more than 30 seconds also counts as post-session time. |
| Soul balance | The soul the player holds to spend. |
| Personal best | The player's longest rally, in hits. |
| Tier | A speed band of the rally's climb, as on the [Soul](../soul/INDEX.md) page. |
| Miss rate | For one ball and one tier, [Sam's](../characters/protagonist.md) misses under [autoplay](2026-12-06-automation-loop.md) divided by Sam's hits, over the last 200 hits there. Only rallies played under autoplay from serve to miss count. |
| Expected rally | The rally Sam is expected to play under autoplay with the current ball, built from that ball's miss rates. |
| Post-session rate | The expected soul of a rally divided by its expected time, in soul per minute. |
| Pool | The soul earned in post-session time that the player has not yet collected. |
| Soul cap | The most soul the pool holds. |
