# Offline Play

## TL;DR

Closing the game should not cost progress. Between sessions, the player's automation plays rallies that each reach a share of the player's personal best. Autoplay plays one rally, and the feeder adds one per loaded ball. With the dog, play continues until the pool is full. An upgrade raises the pool's cap. A notification reports the pool, and the player collects it from Sam.

## Problem

The game earns nothing while it is closed. A player who closes it loses the soul their automation would have earned. The game therefore ties the player to keeping it open.

## Answer

### Terms

| Term | Meaning |
|---|---|
| Soul balance | The soul the player holds to spend. |
| Session | The game running, from launch to its last save. |
| Post-session time | The time from a session's last save to the next launch. A running game that draws no frame for more than 30 seconds also counts as post-session time. |
| Post-session rally | A rally the player's automation plays during post-session time. |
| Personal best | The player's longest rally, in hits. |
| Post-session share | The fraction of the personal best a post-session rally reaches, in hits. |
| Post-session pay | The soul a post-session rally earns. |
| Pool | The post-session pay the player has not yet collected. |
| Soul cap | The most soul the pool holds. |
| Tier | A speed band of the rally's climb, as on the [Soul](../soul/INDEX.md) page. |

### Post-session rallies

When post-session time begins, the player's automation plays post-session rallies one after another. The Automation table sets their count. It stops early when post-session time ends or when the pool holds the soul cap.

Each post-session rally reaches the post-session share of the personal best in hits. It then ends in a miss. A post-session rally's post-session pay equals the soul a live rally of the same length earns with the current ball, through the tiers it crosses. A post-session rally lasts as long as its hits take at the current ball's speed, plus the feeder's serve time.

If the game closes during a live rally, then the game finishes that rally as a post-session rally.

### Automation

The player's automation plays the number of post-session rallies this table gives.

| Automation owned | Post-session rallies played |
|---|---|
| None | Only the rally live when the game closed, if one was. |
| Autoplay | One. |
| Autoplay and feeder | One, plus one per ball loaded in the feeder. Each post-session rally spends one loaded ball. |
| Autoplay, feeder and dog | Until post-session time ends or the pool holds the soul cap. The dog returns each missed ball to the feeder. |

If the player owns no dog, then each post-session rally leaves its missed ball on the floor. The feeder empties one ball at a time.

### Post-session time

When the game launches, post-session time runs from the last save to the launch. The game saves every 10 seconds.

If a running game draws no frame for more than 30 seconds, then that gap counts as post-session time. Live play earns nothing for the gap.

If the clock reads earlier than the last save, then post-session time is zero.

### The pool

Post-session pay goes into the pool. While the pool holds the soul cap, post-session rallies earn nothing. When the player collects the pool, the pool empties into the soul balance.

Live play pays into the soul balance directly, with no cap.

### Coming back

When a session starts after post-session time, a notification in the UI bar style appears. It reports the post-session rallies played, the soul in the pool and the balls left in the feeder.

While the player hovers Sam, Sam's card shows the soul in the pool against the soul cap.

When the player collects the pool, its soul flies to the soul balance as a burst of motes.

### Upgrades

Starting values are for tuning. The 30-second gap is one of them.

| Upgrade | Effect | Starts at | Each level |
|---|---|---|---|
| Soul cap | Raises the soul cap. | The post-session pay of one hour of post-session rallies at the starting post-session share | Adds one hour of post-session pay |
| Post-session share | Raises the post-session share. | 0.5 | Adds 0.1, up to 0.9 |

## Why

The personal best exists from the first rally. Post-session pay is therefore always defined. The personal best rises only when the player sets a new record. One great rally raises post-session pay for good, and beating the record is a reason to play.

The post-session share stays below 1. A post-session rally therefore earns less than the same rally played live. Post-session time therefore earns less per hour than a session on autoplay. The game needs no check on whether the player is watching.

Post-session time counts from the last save. A crash or a closed browser tab therefore loses at most 10 seconds of it. A sleeping laptop draws no frames. The 30-second rule pays that gap as post-session time instead of losing it.

The pool stops filling at the soul cap until the player collects it. Relaunching or moving the clock ahead therefore cannot refill it. The game has no trusted clock. The soul cap is therefore the only bound on a clock moved ahead. That risk is accepted.

Without the dog, the feeder empties after its loaded balls. Post-session rallies then stop before the pool holds the soul cap. With the dog, post-session rallies continue until the pool holds the soul cap. The soul cap upgrade matters from the dog onward.

## Alternatives

The first idle plan set a time cap of eight hours. A time cap pays more soul as post-session pay grows. The soul cap stays a fixed amount the player raises.

Post-session pay measured from the last autoplay session is undefined before the first session. One short lucky session can also set it.

## Open Questions

- How the UI bar notification looks, once it is built.
- Which action collects the pool.
- How long the feeder's serve time is, which the feed rate upgrade sets.
