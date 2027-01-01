# Court Bounds and Miss

The court should feel held by friendship, not by walls. This doc opens the closed pong-shape: friendship holds the ball within play, missed balls roll out into the venue.

**Dependencies:** Venue (`../08-venue.md`), Balls (`../08-balls.md`), Items (`../08-items.md`), Roles (`../tech/06-roles.md`).

---

## The friendship-bound

The top of the play area is the friendship-bound. Below it the ball is held by friendship. Above it gravity engages and the ball bends back into play; faster balls turn tighter, slower balls trace wider loops. Either way the ball returns and the held state resumes.

The bound height is set on the court. Later it may be upgradable.

## Miss

A miss is one event: the ball arcs past a paddle on either side. The counter resets, the ball keeps its velocity, falls under gravity, and rolls to rest on the venue floor.

Player-side and partner-side share the same event. The ball got past a paddle, regardless of whose paddle.

## Resting balls

A ball rolled out of the court sits visibly on the venue floor wherever it stopped. Rested balls stay put across rallies, saves, and scene reloads, unless the dog fetches them.

With autoplay, a ball in play when the game closes is in play when it opens again, unless Sam missed it between sessions. Missed balls lie on the floor behind him. Without autoplay, a ball that was in play rests next to Sam.

To put a rested ball back into play, the player drags it onto the court for a manual serve, throws it onto the court, or drags it onto the rack to re-enter the auto-serve loop.

A throw is a ball the player lets go outside the court, at any speed, while Sam has room to levitate another ball. While Sam still has room, a thrown ball joins the rally as it comes over the court and eases into the rally by the time it reaches the middle. A rising throw keeps its angle and the arc above the soul bound bends it, while a falling one levels out. A ball let go over the court, anywhere above its floor, joins and eases in the same way from where it is let go. A throw that lands outside the court, or reaches the court once Sam is full, comes to rest.

Balls can rest anywhere on the venue floor. The shop, workshop, and kit zones absorb them and let them roll to a stop like any other patch. The floor under a rack is a drop target, not a rest surface; a ball that enters it snaps into the rack instead.

## Drag-out distinguished from miss

Where the player owns Pluck, they can pull a live ball out of a rally. A live ball pulled mid-rally back onto the rack is not a miss; the ball enters the inactive state cleanly and the rally continues with whatever balls remain. A live ball dropped outside the court without landing on the rack also drops cleanly: it becomes a throw, and the rally counter is unchanged. It rejoins the rally on reaching the court and otherwise rests on the venue floor. Only crossing a side band fires a miss.

## Temporary balls

Temporary balls clear on their authored expiry regardless of where they land. A missed temporary ball despawns on miss; it does not roll out to rest. This keeps the on-floor population bounded to owned balls only.

## Fetcher dog

The fetcher dog is an upgrade that brings resting balls to the feeder, or to Sam without one. Once bought, it stands in the venue.

The dog walks along the floor to the nearest settled ball, picks it up and carries it to its drop-off. With a feeder, the dog loads the ball into it. Without a feeder, the dog stacks the ball next to Sam, and leaves balls already resting next to Sam where they are. With nothing to fetch, the dog walks back to its spot and lies down.

The dog also fetches between sessions. If it is bought, every ball not in play when the game opens starts in the feeder. Without a feeder, they wait next to Sam.
