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
- With no automation, a rally live when the game closes plays out to its end and pays; nothing more is earned.
- Rallies played away use the feeder's balls. Without the dog, the player comes back to an emptier feeder and balls on the floor.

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

- A notification, in the same style as the UI bar, tells what happened while away: rallies played, soul earned, and balls left in the feeder. The UI bar notification is still to be made.
- Hovering Sam shows the soul waiting in the pool and how full it is against the cap.
- The player collects the pool as a burst of motes.

## Starting values

Starting points for tuning, not settled numbers.

| Value | Start | Each level |
|---|---|---|
| Soul cap | What one hour away pays at the starting share | Adds an hour |
| Away share | Half the personal best | Adds a tenth, up to nine tenths |
