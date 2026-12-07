# Offline Play

## TL;DR

What time away earns: away rallies, each reaching the away share of the player's personal best in hits. What limits it: the court's automation sets how many away rallies run, and away pay stops at the soul cap. What the player sees on return: a notification of what was earned, and the pool shown on Sam until the player collects it.

## Problem

The game earns nothing while it is closed. A player who returns finds the soul balance they left.

## Answer

### Terms

| Term | Meaning |
|---|---|
| Soul balance | The soul the player holds to spend. |
| Time away | The time from the last save to the next launch, or a gap in which a running game drew no frame. |
| Away rally | A rally the court plays during time away. |
| Personal best | The player's longest rally, in hits. |
| Away share | The fraction of the personal best an away rally reaches, in hits. |
| Away pay | The soul an away rally earns. |
| Pool | The away pay the player has not yet collected. |
| Soul cap | The most soul the pool holds. |
| Tier | A speed band of the rally's climb, as on the [Soul](../soul/INDEX.md) page. |

### Away rallies

When time away begins, the court plays away rallies one after another. It stops when time away ends, when the automation stops, or when the pool holds the soul cap.

Each away rally reaches the away share of the personal best, in hits, and ends in a miss. An away rally's away pay equals the soul a live rally of the same length earns with the current ball, through the tiers it crosses. An away rally lasts as long as its hits take at the current ball's speed, plus the feeder's serve time.

If the game closes during a live rally, then the court finishes that rally as an away rally.

### Automation

The automation the player owns sets how many away rallies the court plays.

| Automation owned | Away rallies played |
|---|---|
| None | Only the rally live when the game closed, if one was. |
| Autoplay | One. |
| Autoplay and feeder | One, plus one per ball loaded in the feeder. Each away rally spends one loaded ball. |
| Autoplay, feeder and dog | Until time away ends or the pool holds the soul cap. The dog returns each missed ball to the feeder. |

If the player owns no dog, then each away rally leaves its missed ball on the floor. The feeder then holds one ball fewer per away rally played.

### Time away

When the game launches, time away runs from the last save to the launch. The game saves every 10 seconds.

If a running game draws no frame for more than 30 seconds, then that gap counts as time away. Live play earns nothing for the gap.

If the clock reads earlier than the last save, then time away is zero.

### The pool

Away pay goes into the pool. While the pool holds the soul cap, away rallies earn nothing. When the player collects the pool, the pool empties into the soul balance.

Live play pays into the soul balance directly, with no cap.

### Coming back

When the game launches after time away, a notification in the UI bar style appears. It reports the away rallies played, the soul in the pool and the balls left in the feeder.

While the player hovers Sam, Sam's card shows the soul in the pool against the soul cap.

When the player collects the pool, its soul flies to the soul balance as a burst of motes.

### Upgrades

Starting values are for tuning.

| Upgrade | Effect | Starts at | Each level |
|---|---|---|---|
| Soul cap | Raises the soul cap. | The away pay of one hour of away rallies at the starting away share | Adds one hour of away pay |
| Away share | Raises the away share. | 0.5 | Adds 0.1, up to 0.9 |

## Why

The personal best exists from the first rally, so away pay is always defined. The personal best rises only when the player sets a new record. One great rally raises away pay for good, and beating the record is a reason to play.

The away share stays below 1, so an away rally earns less than the same rally played live. A closed game therefore earns less per hour than an open game on autoplay. The game needs no check on whether the player is watching.

Time away counts from the last save, so a crash or a closed browser tab loses at most 10 seconds of it. A sleeping laptop draws no frames, so the 30-second rule pays its gap as time away instead of losing it.

The pool stops filling at the soul cap until the player collects it, so relaunching or moving the clock ahead cannot refill it. The game has no trusted clock, so the soul cap is the only bound on a clock moved ahead. That risk is accepted.

Without the dog, the feeder empties after its loaded balls, so away rallies stop before the pool holds the soul cap. With the dog, away rallies continue until the pool holds the soul cap, so the soul cap upgrade matters from the dog onward.

## Alternatives

A time cap, which the first idle plan set at eight hours, pays more as away pay per rally grows. The soul cap stays a fixed amount the player raises.

A pay rate measured from the last autoplay session is undefined before the first session. One short lucky session can also set it.

## Open Questions

- How the UI bar notification looks. The UI bar notification is still to be built.
- Which action collects the pool.
- How long the feeder's serve time is, which the feed rate upgrade sets.
- Whether 30 seconds without a frame is the right gap to count a running game as away.
