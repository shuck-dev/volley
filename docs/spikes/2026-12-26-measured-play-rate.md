# Measured Play Rate

## TL;DR

Closing the game should not cost progress. Between sessions, the player earns [soul](../soul/INDEX.md) at the rate [autoplay](2026-12-06-automation-loop.md) earned it live. The game measures two things while autoplay plays: the soul one ball earns per minute, and how long one ball stays in play. Those measures come from the real court, so a new ball, upgrade or character changes them with no other work.

This replaces the simulated rallies in [Post-Session Earning](2026-12-07-post-session-earning.md).

## Problem

The simulation was a second copy of the game's rules. Each thing added to the court needed a matching rule in the simulation, or the player earned the wrong soul between sessions. The [feeder](2026-12-06-automation-loop.md) was the first addition, and its serving rule had to be written twice.

## Answer

### Measuring

A ball-minute is one ball in play for one minute. Two balls in play for one minute make two ball-minutes.

While autoplay is on and the player holds no ball, the game records the soul earned, the ball-minutes played and the balls missed. The soul rate is the soul earned per ball-minute. The ball life is the ball-minutes played per miss. If no ball has been missed yet, then the ball life is all the time recorded.

Recent play counts for more. In the soul rate, play from ten minutes ago counts half. In the ball life, each miss lowers the weight of every earlier ball by a tenth. Both values are starting points for tuning.

### Earning

When a session starts, the game multiplies the soul rate by the ball-minutes played between sessions. That soul joins the soul balance at once.

| Automation the player owns | Ball-minutes played between sessions |
|:---:|:---:|
| None | None. |
| Autoplay | One ball life for each ball in play when the game closed. |
| Autoplay and feeder | The same, plus one ball life for each ball served. |
| Autoplay, feeder and dog | The average number of balls in play, for the whole time. |

If the game was closed for less than one ball life, then each ball plays for the time the game was closed.

### Balls on return

The feeder holds the balls it did not serve. Served and missed balls lie on the court beside [Sam](../characters/protagonist.md). Where the player owns the dog and the feeder, the feeder holds those balls instead.

## Why

### Measuring

The real court already plays by every rule the game has. Measuring that play counts each rule without naming it, including the effects of special balls that the simulation left out.

Two measures are needed because balls run out. The soul rate alone cannot say when play stops for a player without the dog.

Fading older play lets a bought upgrade show in the measures within minutes. Play with a ball in the player's hand stays out, so the player cannot raise the rate by hand.

### Earning

Rate times time gives one answer for any absence at once, however long the absence was.

The soul cap is gone, so the player who owns the whole loop earns for the whole absence. Closing the game then costs no progress.

### Balls on return

The earlier spike chose a simulation because a rate cannot say which balls were used. The feeder's interval and the time closed give the number of balls served, and a fixed place for missed balls gives the rest.

## Alternatives

Running the real court fast-forward at launch would also need no second set of rules. One ball on an undrawn court ran about 53 times faster than live play in a single two-minute test. At that speed, a day away would take about 27 minutes to play.

Rules shared between live play and a simulation keep the two in step. Each new thing still needs its rules written in that shared form, and effects that depend on physics need an approximation.

The [first idle plan](2026-03-21-idle-play.md) also sampled what autoplay earned. It capped the absence at eight hours.

## Open Questions

- How quickly older play should fade from each measure.
- Whether two balls in play earn twice what one ball earns.
