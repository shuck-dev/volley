# Post-Session Earning

## TL;DR

Closing the game should not cost progress. Post-session time runs from a session's last save to the next launch. In that time, the player earns [soul](../soul/INDEX.md) as fast as autoplay rallies between [Sam](../characters/protagonist.md) and the [partner](../partner/INDEX.md) earn it live. Their misses set that pace. Better play under [autoplay](2026-12-06-automation-loop.md) earns more between sessions.

The soul waits in a pool, up to a cap that an upgrade raises. The player collects the pool from Sam at any time.

What the player gains grows with each piece of automation. Without autoplay, the player earns nothing. With autoplay, Sam plays out the rallies in progress when the game closes. The [feeder](2026-12-06-automation-loop.md) adds a serve after each miss while its balls last. With the [dog](2026-12-06-automation-loop.md) returning missed balls to the feeder, play continues until the pool is full. When a session starts, the court shows what Sam did while the game was closed.

## Problem

While the game is closed, Sam stops rallying and the player earns nothing. The player must keep the window open to gain soul.

## Answer

### Time

Each launch of the game starts a session, which ends at the game's last save before it closes. Post-session time runs from that last save to the next launch. A game that freezes while open, such as on a sleeping laptop, stays in its session and earns nothing during the freeze.

The game remembers the latest clock time it has read. If a launch reads an earlier time, then the clock was moved back. Until the clock passes the remembered time again, the player earns nothing in post-session time. The [goblin](https://github.com/shuck-dev/volley/issues/1417) antagonises the player for moving the clock back.

### Earning

Between sessions, the player earns what autoplay rallies with the balls in play earn live. The game simulates those rallies under the live rally rules. Soul varies from one absence to the next, the same as in live play.

The game keeps a miss rate for each ball and tier: a weighted average of recent hits by Sam and the partner. Those miss rates set how long the rallies last. Rally length sets the soul they pay. No rally runs past the personal best, the most hits Sam and the partner have made in one rally. Rallies with player input never count toward a miss rate.

| Automation the player owns | The player earns from |
|:---:|:---:|
| None | Nothing. |
| Autoplay | The rallies in progress when the game closes, played out. |
| Autoplay and dog | The same rallies. With no feeder, no one serves another ball. |
| Autoplay and feeder | Those rallies, plus one rally per loaded ball, served on the feeder's timer. |
| Autoplay, feeder and dog | Every rally until the pool is full. |

### Pool and return

The pool holds post-session soul up to the soul cap. Once full, the pool stops filling until the player collects it. During live play, soul goes straight into the soul balance with no cap.

When a session starts, every ball is where post-session play left it. The feeder holds only its unused balls. Missed balls lie on the floor unless the dog fetched them back. This retires the spawn stack at launch.

When a session starts with soul in the pool, a tag pops out of the [interface bar](https://github.com/shuck-dev/volley/issues/1433) with the pool's total and the balls left in the feeder. While the player hovers over Sam, Sam's hover card shows the pool against the soul cap.

### Upgrades

| Upgrade | Effect |
|:---:|:---:|
| Soul cap | Lets the pool hold more soul. |
| [Balls in play](2026-12-06-automation-loop.md) | Raises how many balls the feeder keeps in play at once. |

## Why

### Time

A frozen game sits in front of the player with nothing moving on screen. It should earn nothing.

The game has no trusted clock. Most players who set the clock forward set it back later. The remembered time catches that return. The goblin turns the catch into play.

### Earning

Live play and the simulation share one set of rally rules. Post-session soul cannot drift from what the same rallies pay live.

Tying the rate to autoplay links post-session soul to the upgrades the player already buys. With autoplay, the feeder and the dog, closing the game earns what leaving it open earns. Closing the game then costs no progress.

A weighted average follows improvement quickly. One lucky streak moves it only a little. Leaving out rallies with player input stops the player from raising the rate by hand.

### Pool and return

The soul cap bounds what one absence earns. To earn more, the player comes back and collects. The court on return shows the player what Sam did while the game was closed.

## Alternatives

Calculating the expected soul instead of simulating gives the same pay for the same absence. It cannot say which balls were used or where rallies ended. The court on return would then have to invent its state.

A fixed share of the personal best gives every rally the same length. That length is a chosen number, not a measure of how Sam and the partner play.

The [first idle plan](2026-03-21-idle-play.md) capped post-session earning at eight hours. A time cap grows in value whenever the rate grows. The soul cap stays fixed until the player buys its next level.

A window of the last 200 hits per tier needs placeholder hits for tiers Sam rarely reaches. That window also shows an upgrade only after 200 new hits.

## Open Questions

- Which input collects the pool.
- The weighted average's step size and each tier's starting miss rate.
- Whether the personal best counts the hits on one ball or across all balls in play.
- The soul cap's starting amount and how much each level adds.

## Terms

| Term | Meaning |
|:---:|:---:|
| Session | The time from a launch of the game to its last save before it closes. |
| Post-session time | The time from a session's last save to the next launch. |
| Personal best | The most hits Sam and the partner have made together in one rally. |
| Miss rate | For one ball and one tier, a weighted average of how often Sam or the partner fails to return the ball, favouring recent play. |
| Pool | Soul from post-session time that the player has not yet collected. |
| Soul cap | The pool's maximum soul. |
