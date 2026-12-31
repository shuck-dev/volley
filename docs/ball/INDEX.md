# Ball

What a ball does in a rally and out of one, and how it is built.

## In a rally

A plain ball in a rally flies straight, with no gravity. Above the [soul bound](../court/bounds.md), it bends back down in an arc at the same speed. Hits speed it up through its [speed tiers](speed-tiers.md).

## Out of a rally

A missed ball slows, falls and rolls to rest in the venue. A Goop split is not owned, so it vanishes on a miss. The player can pick up an owned ball and drop it on the [court](../court/INDEX.md), in the [Kit](../kit/INDEX.md), in the feeder or loose in the venue. A ball dropped on the court joins the rally while Sam has room to levitate it.

A paddle can hit a loose ball, which flies off and stays out of the rally.

## How it is built

`Ball` (`scripts/entities/ball/ball.gd`) is a physics body that is always in one state. The state sets its gravity, damping and collision.

- **Normal:** in a rally, flying flat.
- **Arc:** in a rally, above the soul bound.
- **Rest:** loose in the venue, under gravity.
- **Held:** a Goop split on the cursor.
- **Stored:** an owned ball on the cursor.

`BallTracker` holds the balls in play or at rest. `BallManager` knows which balls the player owns and where each one is, and that is what gets saved.

A ball in the Kit or the feeder has no body, only a key and an icon. Picking up an owned ball frees any body it had and makes a new one.

### Adding a ball

A new ball needs a scene that inherits `scenes/balls/ball.tscn`, a ball definition in `resources/items/`, an icon at `assets/balls/<key>.png` and its line in `BallManager`'s list. It needs a script only if it behaves differently. The [roster](roster.md) has the designs.

For where a new ball rule goes in the code, see [Best Practices](https://github.com/shuck-dev/volley/blob/main/BEST_PRACTICES.md#a-new-ball-rule-goes-outside-ballgd).
