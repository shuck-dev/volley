# Offline Play

## TL;DR

What time away earns: away rallies, each paying the away share of the player's personal best. What limits it: the court's automation sets how many away rallies run, and the soul cap bounds the pool they fill. What the player sees on return: a notification of what was earned, and the pool waiting on Sam to be collected.

## Problem

The game earns nothing while it is closed. A player who returns finds the soul balance they left.

## Answer

### Terms

| Term | Meaning |
|---|---|
| Time away | The time from the last save to the next launch, or a gap in which a running game drew no frame. |
| Away rally | A rally the court plays during time away. |
| Personal best | The player's longest rally, in hits. |
| Away share | The fraction of the personal best an away rally reaches. |
| Pool | The soul away rallies have earned and the player has not yet collected. |
| Soul cap | The most soul the pool holds. |

### Away rallies

When time away begins, the court plays away rallies one after another until time away ends, the automation stops, or the pool is full.

Each away rally reaches the away share of the personal best, in hits, and ends in a miss. It pays what a live rally of that length pays with the current ball, through the tiers it crosses. It lasts as long as its hits take at the current ball's speed, plus one serve.

If the game closes during a live rally, then that rally plays out as an away rally and pays into the pool.

### Automation

The automation the player owns sets how many away rallies the court plays.

| Automation owned | Away rallies played |
|---|---|
| None | Only the rally live when the game closed, if one was. |
| Autoplay | One. |
| Autoplay and feeder | One, plus one per ball loaded in the feeder. Each away rally spends one loaded ball. |
| Autoplay, feeder and dog | Until time away ends or the pool is full. The dog returns each missed ball to the feeder. |

Where the player owns no dog, each missed ball stays on the floor, and the player returns to an emptier feeder.

### Time away

When the game launches, time away runs from the last save to the launch. The game saves every 10 seconds, so a crash or a closed browser tab loses at most 10 seconds.

If a running game draws no frame for more than 30 seconds, then that gap counts as time away. A sleeping laptop is the common case. Live play earns nothing for the gap.

If the clock reads earlier than the last save, then time away is zero.

### The pool

Away rallies pay into the pool. While the pool holds the soul cap, away rallies earn nothing. When the player collects the pool, it empties.

Live play pays straight to the soul balance, with no cap, whether or not anyone is watching.

### Coming back

When the game launches after time away, a notification in the UI bar style appears. It reports the away rallies played, the soul in the pool and the balls left in the feeder.

While the player hovers Sam, Sam's card shows the soul in the pool against the soul cap.

When the player collects the pool, its soul flies to the balance as a burst of motes.

### Upgrades

Starting values are for tuning.

| Upgrade | Effect | Starts at | Each level |
|---|---|---|---|
| Soul cap | Raises the soul cap. | What one hour of away rallies pays at the starting away share | Adds one hour's pay |
| Away share | Raises the away share. | 0.5 | Adds 0.1, up to 0.9 |

## Why

The personal best exists from the first rally, so the away rate is always defined. It rises only when the player sets a new record. One great rally raises away pay for good, and beating the record is a reason to play.

The away share stays below 1, so an away rally earns less than the same rally played live. Closing the game never beats leaving it running.

The away share and the automation are balanced so open and closed play both pay fairly. Balance replaces any check on whether the player is watching.

The pool stops filling at the soul cap until the player collects it, so relaunching or setting the clock forward cannot refill it. The game has no trusted clock, so the soul cap is the only bound on a clock set forward, and that risk is accepted.

Without the dog, the court stops before the pool fills. The soul cap matters once the dog closes the loop.

## Alternatives

A time cap, which the first idle plan set at eight hours, pays more as the earn rate grows. The soul cap stays a fixed ceiling the player raises.

A rate measured from the last autoplay session is undefined before the first session, and one short lucky session can set it.

## Open Questions

- How the UI bar notification looks. The UI bar notification is still to be built.
- Which action collects the pool.
- The 30-second gap that counts a running game as away, which is a starting value for tuning.
