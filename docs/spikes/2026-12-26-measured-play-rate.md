# Measured Play Rate

## TL;DR

Closing the game should not cost progress. Between sessions, the player earns [soul](../soul/INDEX.md) at the rate they lately earned it live. The game measures that rate from all live play, so a new ball, upgrade or character changes it with no other work. The automation the player owns sets how long the rate is paid for: ten minutes with [autoplay](2026-12-06-automation-loop.md), ten more for each ball loaded in the feeder, and the whole time with the feeder and the dog.

This replaces the simulated rallies in [Post-Session Earning](2026-12-07-post-session-earning.md).

## Problem

The simulation was a second copy of the game's rules. Each thing added to the court needed a matching rule in the simulation, or the player earned the wrong soul between sessions. The [feeder](2026-12-06-automation-loop.md) was the first addition to need one, and [#1804](https://github.com/shuck-dev/volley/pull/1804) wrote its serving rule a second time.

## Answer

### Rate

While the game is open, it records the [soul](../soul/INDEX.md) earned and the time played, whether the player or [autoplay](2026-12-06-automation-loop.md) moves Sam. The rate is that soul divided by that time. Time with no ball in play counts too. Soul and time both count half after ten more minutes of play, a starting point for tuning.

### Paid time

When a session starts, the soul earned is the rate times the paid time. That soul joins the soul balance at once.

| Automation the player owns | Paid time |
|:---:|:---:|
| None | None. |
| Autoplay | Up to 10 minutes. |
| Autoplay and [feeder](2026-12-06-automation-loop.md) | Up to 10 minutes, plus 10 minutes for each loaded ball. |
| Autoplay, feeder and [dog](2026-12-06-automation-loop.md) | All the time the game was closed. |

Both ten-minute values are starting points for tuning. Autoplay is on when the game opens. When the game closes, the player is paid whether autoplay was on or off.

### Balls on return

After the first ten minutes, the feeder uses one loaded ball for each ten minutes started. The used balls lie on the court beside [Sam](../characters/protagonist.md). Where the player owns the dog and the feeder, the feeder keeps every ball.

## Why

### Rate

Live play already follows every rule the game has. Measuring that play counts each rule without naming it, including the effects of special balls that the simulation left out.

Counting all play means the player loses nothing by forgetting to switch autoplay on. Fading older play lets a bought upgrade show in the rate within minutes.

### Paid time

The rate alone gives no reason to buy the feeder or the dog. In a test of ten game minutes, Sam kept one ball up under autoplay without a miss and earned 46 soul a minute. With three balls served again after each miss, Sam missed 20 times and earned 8 soul a minute.

The feeder and the dog therefore set how long play lasts between sessions, not how fast it earns. Loading the feeder before closing the game is worth doing, and so is each level of Feeder Capacity.

### Balls on return

The earlier spike chose a simulation because a rate cannot say which balls were used. A fixed time for each ball gives that number.

## Alternatives

Paying each ball for as long as balls last in live play needs no fixed time. Under autoplay one ball lasted a full 20-minute test, so that measure only told how long the player had left the game running.

Running the real court fast-forward at launch would also need no second set of rules. In a single test of two game minutes, one ball on an undrawn court ran about 53 times faster than live play. At that speed, a day away would take about 27 minutes to play.

The [first idle plan](2026-03-21-idle-play.md) also sampled what autoplay earned. It capped the absence at eight hours.

## Open Questions

- How quickly older play should fade from the rate.
- How long autoplay and each loaded ball should be paid for.
