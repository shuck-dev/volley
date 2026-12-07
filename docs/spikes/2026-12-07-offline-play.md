# Offline Play

## Idea

The court keeps earning while the player is away, so coming back brings soul. Each rally played away pays a share of what the player's personal best rally pays, the court's automation sets how many rallies it plays, and a soul cap, raised on the upgrade board, stops it generating forever.

## Shape

**What time away earns**

- Each rally played away climbs to a share of the player's personal best volley count and ends in a miss there, paying with the current ball for the tiers it crossed.
- The share starts at half and its upgrade stops short of the full personal best, so time away earns less than live play and closing the game never beats leaving it running.
- The personal best exists from the first rally and only goes up, so the rate is always defined. One great rally raises what time away earns for good: the record is earned, so it pays. Beating it is a reason to play.
- Away pay rises in steps as the share crosses tier ceilings, matching the steps of the climb in live play.
- An away rally takes as long as its hits would at the current ball's speed, plus the serve after the miss, so time away plays no faster than the court would.
- The automation sets how many rallies the court plays: autoplay alone plays one, the feeder adds one per loaded ball, and with the dog play runs on.

**When time is away**

- Time away counts from the last save, so a crash or a closed browser tab still counts.
- A long gap in an open game, such as a sleeping laptop, is paid as time away and only as time away, so no gap is counted twice.
- There is no trusted clock. A clock that reads earlier than the last save earns nothing; a clock set forward is bounded only by the soul cap, and that risk is accepted.

**The soul cap**

- Soul earned away gathers in one pool, up to the soul cap. A full pool earns nothing more until the player collects it, so relaunching or a clock set forward cannot refill it.
- An open game earns by playing, with no check on whether anyone is watching. The away share and the automation rates are balanced so leaving the game open and closing it both pay fairly.
- The cap is an upgrade on the upgrade board; each level holds more.
- Without the dog the court stops before reaching the cap, so the cap starts to matter once the dog closes the loop.

| Upgrade | Felt as |
|---|---|
| Soul cap | A longer time away still pays in full. |
| Away share | Rallies played away come closer to the personal best. |

**Coming back**

- The soul earned waits on the court, and the player collects it as a burst of motes.

## Open questions

- What does a returning player with no automation get: nothing, or a small amount from the start?
- What holds the waiting soul on the court, and does it show how full it is against the cap?
- Does the court show what happened while away, such as rallies played or balls left in the feeder?
- Do rallies played away use up the feeder's balls, leaving an empty feeder and balls on the floor without the dog?
- The starting cap, the starting share, and how much each level raises them, balanced so open and closed play both pay fairly.
