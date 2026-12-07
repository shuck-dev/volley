# Offline Play

## TL;DR

Offline play pays the player for the time the game is closed. Meanwhile the court plays offline rallies, each reaching a share of the player's personal best in hits, as many as its automation allows. Their soul gathers in a capped pool, which a notification reports and the player collects from Sam on return.

## Problem

The game earns nothing while it is closed. A player who returns finds the soul balance they left.

## Answer

### Terms

| Term | Meaning |
|---|---|
| Soul balance | The soul the player holds to spend. |
| Offline time | The time the game is closed: from the last save to the next launch. A running game that draws no frame for more than 30 seconds also counts as closed. |
| Offline rally | A rally the court plays during offline time. |
| Personal best | The player's longest rally, in hits. |
| Offline share | The fraction of the personal best an offline rally reaches, in hits. |
| Offline pay | The soul an offline rally earns. |
| Pool | The offline pay the player has not yet collected. |
| Soul cap | The most soul the pool holds. |
| Tier | A speed band of the rally's climb, as on the [Soul](../soul/INDEX.md) page. |

### Offline rallies

When offline time begins, the court plays offline rallies one after another, up to the count the Automation table sets. It stops early when offline time ends or when the pool holds the soul cap.

Each offline rally reaches the offline share of the personal best, in hits, and ends in a miss. An offline rally's offline pay equals the soul a live rally of the same length earns with the current ball, through the tiers it crosses. An offline rally lasts as long as its hits take at the current ball's speed, plus the feeder's serve time.

If the game closes during a live rally, then the court finishes that rally as an offline rally.

### Automation

The automation the player owns sets how many offline rallies the court plays.

| Automation owned | Offline rallies played |
|---|---|
| None | Only the rally live when the game closed, if one was. |
| Autoplay | One. |
| Autoplay and feeder | One, plus one per ball loaded in the feeder. Each offline rally spends one loaded ball. |
| Autoplay, feeder and dog | Until offline time ends or the pool holds the soul cap. The dog returns each missed ball to the feeder. |

If the player owns no dog, then each offline rally leaves its missed ball on the floor, until the feeder is empty.

### Offline time

When the game launches, offline time runs from the last save to the launch. The game saves every 10 seconds.

If a running game draws no frame for more than 30 seconds, then that gap counts as offline time. Live play earns nothing for the gap.

If the clock reads earlier than the last save, then offline time is zero.

### The pool

Offline pay goes into the pool. While the pool holds the soul cap, offline rallies earn nothing. When the player collects the pool, the pool empties into the soul balance.

Live play pays into the soul balance directly, with no cap.

### Coming back

When the game launches after being closed, a notification in the UI bar style appears. It reports the offline rallies played, the soul in the pool and the balls left in the feeder.

While the player hovers Sam, Sam's card shows the soul in the pool against the soul cap.

When the player collects the pool, its soul flies to the soul balance as a burst of motes.

### Upgrades

Starting values, including the 30-second gap, are for tuning.

| Upgrade | Effect | Starts at | Each level |
|---|---|---|---|
| Soul cap | Raises the soul cap. | The offline pay of one hour of offline rallies at the starting offline share | Adds one hour of offline pay |
| Offline share | Raises the offline share. | 0.5 | Adds 0.1, up to 0.9 |

## Why

The personal best exists from the first rally, so offline pay is always defined. The personal best rises only when the player sets a new record. One great rally raises offline pay for good, and beating the record is a reason to play.

The offline share stays below 1, so an offline rally earns less than the same rally played live. A closed game therefore earns less per hour than an open game on autoplay. The game needs no check on whether the player is watching.

Offline time counts from the last save, so a crash or a closed browser tab loses at most 10 seconds of it. A sleeping laptop draws no frames, so the 30-second rule pays its gap as offline time instead of losing it.

The pool stops filling at the soul cap until the player collects it, so relaunching or moving the clock ahead cannot refill it. The game has no trusted clock, so the soul cap is the only bound on a clock moved ahead. That risk is accepted.

Without the dog, the feeder empties after its loaded balls, so offline rallies stop before the pool holds the soul cap. With the dog, offline rallies continue until the pool holds the soul cap, so the soul cap upgrade matters from the dog onward.

## Alternatives

A time cap, which the first idle plan set at eight hours, pays more soul as offline pay grows. The soul cap stays a fixed amount the player raises.

Offline pay measured from the last autoplay session is undefined before the first session. One short lucky session can also set it.

## Open Questions

- How the UI bar notification looks, once it is built.
- Which action collects the pool.
- How long the feeder's serve time is, which the feed rate upgrade sets.
