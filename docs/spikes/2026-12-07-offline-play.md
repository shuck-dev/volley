# Offline Play

## TL;DR

Closing the game should not cost progress. Post-session time starts at a session's last save and ends at the next launch. In that time, the player earns soul at a rate predicted from [Sam's](../characters/protagonist.md) misses under [autoplay](2026-12-06-automation-loop.md). Each expected rally stops at the player's personal best. With autoplay alone, the rate holds for one rally. Without autoplay, the rate is zero. The [feeder and the dog](2026-12-06-automation-loop.md) complete the loop and keep Sam playing until the next launch.

The soul goes into a pool with an upgradeable cap. That pool stays with Sam until the player collects its soul. Meanwhile, the game shows the pool's total in a notification at each launch with soul in the pool.

## Problem

Today the player earns nothing while the game is closed. Sam's autoplay rallies end when the game does. To keep earning, the player must leave the game open.

## Answer

### Post-session time

A session is one run of the game. Post-session time starts at a session's last save and ends at the next launch. The game saves every 10 seconds.

Live play is play during a session. If a running game draws no frame for more than 30 seconds, then the game counts that gap as post-session time. The gap follows every rule below. Live play pays nothing for that gap.

### Autoplay is required

If the player does not own [autoplay](2026-12-06-automation-loop.md), then the player earns nothing in post-session time. A rally in progress at the close ends there. Its hits before the close pay as live play.

### Automation

Autoplay plays the rally. The [feeder](2026-12-06-automation-loop.md) serves the next ball. The [dog](2026-12-06-automation-loop.md) fetches each missed ball back to the feeder. Together, these three form the loop of serve, rally and fetch.

The post-session rate is the soul the player earns per minute of post-session time. An expected rally is the average rally [Sam](../characters/protagonist.md) plays under autoplay, worked out from Sam's miss rates. The pool holds the soul earned in post-session time until the player collects that soul. How long the post-session rate holds depends on the automation the player owns.

| Automation the player owns | The post-session rate holds for |
|---|---|
| None | No time. |
| Autoplay | One expected rally, with the ball in play. |
| Autoplay and feeder | One expected rally with the ball in play, plus one more per ball loaded in the feeder. Each extra rally uses up one loaded ball. |
| Autoplay, feeder and dog | All of post-session time, until the pool is full. The dog returns each missed ball to the feeder. |

If the player owns no dog, then each missed ball stays on the floor.

### The post-session rate

A tier is a speed band of the rally's climb, as the [Soul](../soul/INDEX.md) page sets out. The expected rally climbs through the current ball's tiers in order. After the last tier, the rally enters the ball's final consolidation window.

A tier's miss rate is the chance that Sam misses any one hit in that tier. At each hit, that chance decides whether the rally ends. The personal best is the player's longest rally. Any rally that reaches the personal best stops at that length.

An expected rally and a live rally of the same length pay the same soul with the current ball. An expected rally lasts for its hits at the current ball's speed plus the feeder's serve time. Where the player owns the dog, the dog's return trip adds to each rally's length. The post-session rate averages soul and time over every point where the rally can end.

### The miss rate

While Sam plays a rally under autoplay from serve to miss, the game records each hit and the miss for that ball and tier. The game skips any rally in which the player gives input. The miss rate for a tier counts the last 200 hits in that tier. Each tier starts with 200 default hits at its default miss rate. Each recorded hit replaces the oldest default hit.

### The pool

The player's post-session soul goes into the pool. While the pool is full, the player earns nothing in post-session time. The soul balance is the soul the player holds to spend. When the player collects the pool, the pooled soul moves to the soul balance. Collecting an empty pool changes nothing.

During live play, the player's soul goes straight into the soul balance with no cap.

### Coming back

When a session starts with soul in the pool, the game shows a notification. It reports the soul in the pool and the balls still in the feeder. The notification uses the style of the UI bar's notifications, which are still to be built.

While the player hovers over Sam, the game shows the soul in the pool against the soul cap on Sam's hover card.

When the player collects the pool, the soul flies to the soul balance as a burst of motes.

### Upgrades

These values are starting points for tuning: the 10-second save interval, the 30-second gap, the 200 default hits and the default miss rates.

| Upgrade | Effect | Starts at | Each level |
|---|---|---|---|
| Soul cap | Raises the most soul the pool holds. | A fixed amount of soul | Adds a fixed amount of soul |

### Clock changes

The game stores the latest clock time it has read in each save. If the clock at a launch reads earlier than that stored time, then the player moved the clock forward before. Until the clock passes the stored time, the player earns nothing in post-session time. In addition, the [goblin](https://github.com/shuck-dev/volley/issues/1417) antagonises the player for the clock change. How the goblin does so is for the goblin spike to settle.

## Why

Post-session rallies are autoplay rallies. Their soul should follow how well [Sam](../characters/protagonist.md) plays under [autoplay](2026-12-06-automation-loop.md). Any upgrade that makes Sam miss less under autoplay raises the post-session rate too. No separate post-session upgrade is needed.

The miss rate counts the last 200 hits in a tier. One lucky or unlucky session cannot swing it far. Default hits stand in for a tier Sam rarely reaches. Recorded hits replace them one at a time.

The game keeps separate stats for each ball. An easy ball's record cannot lift a hard ball's rate. The game also counts only whole autoplay rallies, from serve to miss. A player who picks out easy stretches records nothing.

The personal best caps the expected rally. A post-session rally never outlasts the player's best live rally. Soul grows faster with each hit as a rally climbs the tiers. For that reason, the rate averages soul over every possible ending. The soul of an average-length rally would come out too low.

With all three pieces of automation, the post-session rate matches what the player earns in live play on autoplay. Closing the game costs no progress. The game needs no check on whether the player is watching.

Post-session time starts at the last save. A crash or a closed browser tab loses at most the 10 seconds of live play since that save. While a laptop sleeps, the game draws no frames. The 30-second rule pays that sleep as post-session time.

The soul cap stops the pool growing without end. Until the player collects the pool, a relaunch adds nothing past the cap.

The game has no trusted clock. A clock set forward looks like a real absence. Most players who set the clock forward restore it later, because other software depends on the real time. The restored clock reads earlier than the stored time. Until the real clock passes the stored time, the player earns nothing for that span. The goblin turns that penalty into play.

Without the [dog](2026-12-06-automation-loop.md), the [feeder](2026-12-06-automation-loop.md) runs out after its loaded balls. Post-session earning stops there, before the pool is full. With the dog, post-session earning continues until the pool is full. The soul cap upgrade matters once the player owns the dog.

## Alternatives

A fixed share of the personal best gives every rally the same length. That length is a chosen number, not a measure of how [Sam](../characters/protagonist.md) plays under [autoplay](2026-12-06-automation-loop.md).

The [first idle plan](2026-03-21-idle-play.md) capped post-session play at eight hours. A time cap pays more soul whenever the post-session rate grows. The soul cap stays fixed until the player buys its next level.

A rate taken from the last autoplay session alone rests on too few hits. One short lucky session could set that rate.

## Open Questions

- What the UI bar notification looks like.
- Which input collects the pool.
- The feeder's serve time at each level of the feed rate upgrade.
- The default miss rate for each tier.
- The soul cap's starting amount and how much each level adds.

## Terms

| Term | Meaning |
|---|---|
| Session | One run of the game, from launch to its last save. |
| Post-session time | The time from a session's last save to the next launch, plus any gap of more than 30 seconds in which a running game draws no frame. |
| Live play | Play during a session. |
| Loop | Serve, rally and fetch, repeated without the player. |
| Soul balance | The soul the player holds to spend. |
| Personal best | The player's longest rally, in hits. |
| Tier | A speed band of the rally's climb, as on the [Soul](../soul/INDEX.md) page. |
| Miss rate | For one ball and one tier, the chance that Sam misses one hit under autoplay, counted over the last 200 hits in that tier. |
| Expected rally | The average rally Sam plays under autoplay with the current ball, worked out from that ball's miss rates. |
| Post-session rate | The soul the player earns per minute of post-session time: the expected rally's average soul divided by its average length in time. |
| Pool | Soul earned in post-session time that the player has not yet collected. |
| Soul cap | The most soul the pool holds. |
