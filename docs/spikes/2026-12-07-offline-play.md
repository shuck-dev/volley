# Offline Play

## TL;DR

The court keeps earning while the player is away. Each rally played away pays a share of what the player's personal best rally pays, the court's automation decides how many rallies it plays, and the soul gathers in one pool, capped by an upgrade, that the player collects on coming back.

## Problem

Nothing is earned while the game is closed, so coming back brings no news. Earning away needs a rate that is always defined and that one lucky session cannot inflate, a limit so the court cannot generate forever, and a return the player notices.

## Answer

**What a rally away pays.** Each rally played away climbs to a share of the player's personal best volley count and ends in a miss there. It pays with the current ball for the tiers it crossed, so away pay rises in steps as the share crosses tier ceilings, as the climb does in live play. The share starts at half.

**How many rallies the court plays.** The automation decides. Autoplay alone plays one rally, the feeder adds one per loaded ball and spends that ball, and with the dog play runs on. With no automation, a rally live when the game closes plays out to its end and pays, and nothing more is earned. Without the dog, the player comes back to an emptier feeder and balls on the floor. An away rally takes as long as its hits would at the current ball's speed, plus the serve after the miss.

**When time counts as away.** Time away counts from the last save, so a crash or a closed browser tab still counts. A long gap in an open game, such as a sleeping laptop, is paid as time away and only as time away. A clock that reads earlier than the last save earns nothing.

**The soul pool.** Soul earned away gathers in one pool, up to the soul cap. A full pool earns nothing more until the player collects it. An open game earns by playing, with no check on whether anyone is watching.

**Coming back.** A notification, in the same style as the UI bar, reports the rallies played, the soul earned and the balls left in the feeder. Hovering Sam shows the soul waiting and how full the pool is. The player collects it as a burst of motes.

| Upgrade | Felt as | Starts at | Each level |
|---|---|---|---|
| Soul cap | A longer time away still pays in full. | What one hour away pays at the starting share | Adds an hour |
| Away share | Rallies played away come closer to the personal best. | Half the personal best | Adds a tenth, up to nine tenths |

The starting values are points for tuning, not settled numbers.

## Why

The personal best exists from the first rally and only goes up, so the rate is always defined. One great rally raises away pay for good: the record is earned, so it pays, and beating it is a reason to play.

The share stays below the full personal best, so time away earns less than live play and closing the game never beats leaving it running. The away share and the automation rates are balanced so open and closed play both pay fairly, which is why the game needs no check on whether anyone is watching.

One pool that stops when full means relaunching or setting the clock forward cannot refill it. There is no trusted clock, so the cap is the only guard against a clock set forward, and that risk is accepted.

Without the dog the court stops before the pool fills, so the cap starts to matter once the dog closes the loop.

## Alternatives

A time cap, as the first idle plan had with eight hours, gives more soul as the earn rate grows. A soul cap stays a fixed ceiling the player raises.

A rate measured from the last autoplay session is undefined before the first session, and one short lucky session can set it.

## Open Questions

- How the UI bar notification looks and behaves. It is still to be made.
