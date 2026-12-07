# Post-Session Earning

## TL;DR

Closing the game should not cost progress. Post-session time runs from a session's last save to the next launch. In that time, the player earns the average [soul](../soul/INDEX.md) per minute of rallies under [autoplay](2026-12-06-automation-loop.md), summed over every ball in play. That average comes from how often [Sam](../characters/protagonist.md) and the [partner](../partner/INDEX.md) miss because each miss decides where a rally ends. No rally in that average runs past the player's personal best.

What the player gains between sessions grows with each piece of automation. Without autoplay, the player earns nothing. With autoplay, Sam plays out the rallies in progress when the game closes. The soul from those rallies waits for the player in a pool. With the [feeder](2026-12-06-automation-loop.md) as well, Sam gets a fresh serve after each miss while loaded balls last. With the [dog](2026-12-06-automation-loop.md) too, Sam keeps rallying until the pool is full because the dog fetches every ball on the floor back to the feeder.

The pool is where post-session soul waits for the player. A soul cap sets the pool's maximum soul. An upgrade raises that cap. The player collects the pool from Sam at any time. When a session starts with soul in the pool, a notification reports the total.

## Problem

While the game is closed, Sam stops rallying and the player earns nothing. The player must keep the window open to gain soul.

## Answer

### Time

Each launch of the game starts a session. A session ends at the game's last save before it closes. Post-session time runs from that last save to the next launch.

The game saves every 10 seconds. After a crash or a closed browser tab, the time since the last save counts as post-session time. The live soul from that span goes unsaved.

Live play is any rally during a session. A game that freezes while open, such as on a sleeping laptop, stays in its session. Nothing changes for the player until the game wakes: no soul and no post-session time.

The game stores the latest clock time it has read in each save. If the clock at a launch reads earlier than that stored time, then the game treats the clock as moved forward at an earlier launch. Until the clock passes the stored time, the player earns nothing in post-session time. The [goblin](https://github.com/shuck-dev/volley/issues/1417) also antagonises the player for the clock change. Its spike decides how.

### Earning

Without [autoplay](2026-12-06-automation-loop.md), the player earns nothing in post-session time. Closing the game ends any rally in progress. The player keeps the live soul from the hits already made in that rally.

The loop is the cycle of serve, rally and fetch that runs without player input. Under autoplay, [Sam](../characters/protagonist.md) returns each ball until a miss. On a timer, the [feeder](2026-12-06-automation-loop.md) serves loaded balls up to its set number in play. The [dog](2026-12-06-automation-loop.md) fetches each missed ball back to the feeder. Together, autoplay, the feeder and the dog form the loop.

Post-session soul waits in a pool for the player. Autoplay, the feeder and the dog each lengthen the time the player earns. This table sets out how long.

| Automation the player owns | The player earns from |
|:---:|:---:|
| None | Nothing. |
| Autoplay | The rallies in progress when the game closes, played out. |
| Autoplay and dog | The same rallies. With no feeder, no one serves another ball. |
| Autoplay and feeder | Those rallies, plus one rally per loaded ball. The feeder serves those balls on its timer, up to its set number in play. |
| Autoplay, feeder and dog | Every rally until the pool is full. The feeder keeps its set number of balls in play. The dog returns each missed ball to the feeder. |

The personal best is the most hits Sam and the partner have made together in one rally. A rally under autoplay climbs through its ball's tiers in order. At the top tier, the ball drops back to that tier's floor and climbs it again, paying on each crossing. At each hit, the rally ends with that tier's miss chance. Any rally that reaches the personal best stops at that many hits.

Chained hit by hit, those miss chances give the probability that a rally ends at each length, from one hit up to the personal best. The player earns the same soul from a post-session rally as from a live rally of the same hits with the same ball. A rally's time adds up its hits at each tier's speed, plus the feeder's serve time. Where the player owns the dog, the dog's return trip adds time to each rally.

Each ball in play has a separate soul per minute: the average soul over every possible rally with that ball, divided by the average time. The post-session rate is the sum over the balls in play. The table above sets how long the player earns at that rate.

A tier is a speed band of the rally's climb, which the [Soul](../soul/INDEX.md) page sets out. For one ball, a tier's miss rate is the chance that Sam or the [partner](../partner/INDEX.md) fails to return the ball on one hit in that tier.

While Sam plays a rally under autoplay from serve to miss, the game records every hit and the miss, from Sam and the partner alike, for that ball and tier. Rallies with player input stay out of that record. Each tier's miss rate starts at a preset value. Every recorded hit moves the rate a small step toward its result: up after a miss, down after a return. The step size sets how fast the rate follows play.

### Pool and return

The soul cap is the pool's maximum soul. At the cap, the pool is full. While the pool is full, the player earns nothing more in post-session time. During live play, each soul the player earns joins the soul balance at once. The soul balance is the soul the player holds to spend.

When the player collects the pool, the soul moves to the soul balance as a burst of motes. An empty pool gives nothing.

When a session starts, the court shows what post-session play left behind. The rallies in progress when the game closed are over. Without the dog, the feeder holds only the balls it did not serve. Each ball it used lies on the floor where Sam missed it. With the dog, every missed ball is back in the feeder.

Every ball starts the session where post-session play left it. The game drops the launch spawn point that stacked the balls.

When a session starts with soul in the pool, the game shows a notification. That notification reports the soul in the pool and the balls still in the feeder. It follows the alert style of the UI bar, which is yet to be built.

While the player hovers over Sam, Sam's hover card shows the soul in the pool as a share of the soul cap.

### Upgrades and starting values

These values are starting points for tuning: the 10-second save interval, the step size and the preset miss rates.

| Upgrade | Effect | Starts at | Each level |
|:---:|:---:|:---:|:---:|
| Soul cap | Lets the pool hold more soul. | A starting amount, still open | An amount per level, still open |
| [Balls in play](2026-12-06-automation-loop.md) | Raises how many balls the feeder keeps in play at once. | One ball | One more ball |

## Why

### Time

Post-session time starts at the last save. After a crash or a closed tab, the player still earns for that time. Only the live soul since that save goes unsaved, at most 10 seconds of it.

A frozen game stays open in front of the player. A screen with no play on it should earn the player no soul.

The game reads the device clock, which the player can set. A clock set forward looks like a real absence. This design assumes that players who set the clock forward restore it later because other software depends on the real time. The restored clock reads earlier than the stored time. Until the real clock passes the stored time, the player earns nothing for that span. During that span, the goblin antagonises the player.

### Earning

A rally in post-session time is a rally under [autoplay](2026-12-06-automation-loop.md). The soul from that rally should follow how well [Sam](../characters/protagonist.md) and the [partner](../partner/INDEX.md) play there. Any upgrade that makes either of them miss less under autoplay raises the post-session rate at no extra cost.

Where the player owns autoplay, the feeder and the dog, the post-session rate matches what the player earns live under autoplay. Closing the game costs no progress. The game credits soul by one rule whether or not the player watches.

The personal best caps every rally in the measure. No post-session rally outlasts the player's best live rally. Soul per hit rises while a rally climbs the tiers. For that reason, a rally of average length earns less soul than the mean over every ending. The rate uses that mean.

Each step weights recent hits above old ones. An upgrade shows in the rate soon after it lands. One lucky streak moves the rate only a few steps. A tier Sam rarely reaches keeps its preset value until play there moves it.

The game keeps a separate set of miss rates for each ball. A gentle ball's results cannot lift a fast ball's rates. Rallies with player input never enter the record. The player cannot raise the miss rates by taking the hard hits by hand.

### Pool and return

The soul cap bounds how much soul the player earns from one absence. To earn more, the player returns and collects the pool.

Without the [dog](2026-12-06-automation-loop.md), the [feeder](2026-12-06-automation-loop.md) runs out of loaded balls. The pool then stops filling, even if it has room. With the dog, the player keeps earning until the pool is full. The soul cap upgrade raises post-session pay once the player owns the dog.

The court on return shows the real result of post-session play. An emptier feeder and balls on the floor tell the player what Sam did while the game was closed.

## Alternatives

In one alternative, every rally ends at a fixed share of the personal best. That length comes from a chosen number. Instead, the miss rate reflects how [Sam](../characters/protagonist.md) plays under [autoplay](2026-12-06-automation-loop.md).

The [first idle plan](2026-03-21-idle-play.md) capped post-session pay at eight hours. A time cap lets the pay grow whenever the post-session rate grows. The soul cap stays fixed until the player buys its next level.

A rate from the last session under autoplay alone counts only that session's hits. One short lucky session could set that rate.

A fixed window of the last 200 hits per tier needs placeholder hits for the tiers Sam rarely reaches. That window also shows an upgrade only after 200 new hits.

## Open Questions

- What the UI bar notification looks like.
- Which input collects the pool.
- The feeder's serve time at each level of the [feed rate upgrade](2026-12-06-automation-loop.md).
- The preset miss rate for each tier.
- Whether the personal best counts the hits on one ball or across all balls in play.
- The soul cap's starting amount and how much each level adds.

## Terms

| Term | Meaning |
|:---:|:---:|
| Session | The time from a launch of the game to its last save before it closes. |
| Post-session time | The time from a session's last save to the next launch. |
| Live play | Any rally during a session. |
| Loop | The cycle of serve, rally and fetch that runs without player input. |
| Soul balance | The soul the player holds to spend. |
| Personal best | The most hits Sam and the partner have made together in one rally. |
| Tier | A speed band of the rally's climb, as the [Soul](../soul/INDEX.md) page sets out. |
| Miss rate | For one ball and one tier, the chance that Sam or the partner fails to return the ball on one hit under autoplay, as a weighted average of recorded hits that favours recent play. |
| Balls in play | The balls Sam rallies at once. |
| Post-session rate | The soul per minute the player earns in post-session time, summed over the balls in play. For each ball, it is the average soul over every possible rally under autoplay, divided by the average time. |
| Pool | Soul from post-session time that the player has not yet collected. |
| Soul cap | The pool's maximum soul. |
