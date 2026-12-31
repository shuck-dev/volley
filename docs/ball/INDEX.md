# Ball

The states a ball moves through, who tracks it, and where a new ball rule goes in the code. The mechanics of the court live in [Court](../court/INDEX.md).

## Ball states

A ball has a body in the world while it is in play, at rest or on the cursor. In the Kit, in the feeder or carried by the dog, the ball is only its key and a picture. `Ball.play_state` holds the body's state. Each state sets the body's gravity, damping, collision and physics material.

```mermaid
stateDiagram-v2
    [*] --> PLAY: served or split off
    [*] --> OUT_REST: left in the venue
    [*] --> STORED: owned ball picked up

    state PLAY {
        PLAY_NORMAL --> PLAY_ARC: rises above the soul bound
        PLAY_ARC --> PLAY_NORMAL: falls below the soul bound
    }

    PLAY --> OUT_REST: miss
    OUT_REST --> PLAY: thrown onto the court
    PLAY --> OUT_HELD: temporary ball picked up
    OUT_HELD --> PLAY: temporary ball released on the court
    OUT_HELD --> [*]: temporary ball released in the venue
    PLAY --> [*]: owned ball picked up, or a split merged back
    OUT_REST --> [*]: picked up, fetched, or a temporary ball after its miss
    STORED --> [*]: released
```

| State | When | What the body does |
|---|---|---|
| `PLAY_NORMAL` | In a rally, at or below the [soul bound](../court/bounds.md) | Flies straight at its rally speed, with no gravity. |
| `PLAY_ARC` | In a rally, above the soul bound | Bends back down at its rally speed. The court's arc rule bends it, with engine gravity off. |
| `OUT_REST` | After a miss, or left in the venue | Falls under gravity, slows and rolls to rest. |
| `OUT_HELD` | A temporary ball on the cursor | Frozen, with no collision. Its misses do not count. |
| `STORED` | An owned ball on the cursor | Frozen, with no collision. |

A paddle hit launches a ball in `OUT_REST` with a bouncier material and without the added damping. The ball stays out of play.

When the player picks up an owned ball, any body it has is freed and a new one in `STORED` is drawn on the cursor. When the player releases that ball, the drop target makes a new body or keeps the ball as a picture. A temporary ball, such as a [Goop Ball](roster.md)'s split, keeps one body throughout because no owned copy exists to make it from.

## Ownership

`BallTracker` is the parent of every ball in play or at rest, and keeps the list of them. It emits `ball_added` when a ball joins that list and `ball_removed` when a ball leaves it. Clearing the save empties the list without that signal. `BallManager` owns which balls the player has and where each one is, and that is what the save holds. A temporary ball is on the tracker's list and stays out of the save.

## Drag and drop

When the player releases a ball, the drag controller asks every drop target whether it accepts the ball there. The accepting target with the lowest priority number takes it. If no target accepts, then the ball stays on the cursor and the controller asks again each frame.

## Where a ball rule goes

`Ball` holds the body and its play state. Every other rule has a separate home, so that `ball.gd` stays small as balls gain features. To place a new rule, ask these questions in order and stop at the first yes.

| Question | Where the rule goes |
|---|---|
| 1. Is it another object's concern, such as a court sound, a reward or the list of balls? | That object, listening to a `Ball` signal. `Ball` gains no new autoload read or call to its owner. |
| 2. Does it change the play state, or how the body is set up: its gravity, damping, collision, material or freeze? | `Ball`, as an `enter_*` method or a `PlayState`. |
| 3. Is it a rule or a count that every ball has and keeps between frames? | A part of the ball: a `RefCounted` class named `Ball` and a noun. It may keep a tween made through the ball. |
| 4. Is it drawn, played as a sound or tuned in the inspector? | A child node, wired by a scene signal or an export. |
| 5. Does it differ from one ball type to another? | A hook that the ball type overrides. |

A pull request that adds a field or a signal to `Ball` names the question that put it there.

### Parts

| Part | What it holds |
|---|---|
| `BallRally` | The soul banked in a rally, its multiplier and the ball's pace. |
| `BallPace` | The speed, and its climb up the [speed tiers](speed-tiers.md). |
| `BallThrow` | A throw's flight, and the ease into the rally. |
| `BallMiss` | Whether a miss counts, and the ease down after one. |

### Child nodes

| Child node | What it holds |
|---|---|
| `GrabArea` | The size of the area a press grabs, and whether it takes presses. |
| `BallShake` | The shake on a tier advance. |
| `ConsolidationCue` | The star burst on a tier advance. |

### Hooks

| Hook | A ball type overrides it to |
|---|---|
| `refresh_scaled_speed()` | Set a different speed from its pace, as the Cadence Ball does. |
| `_intercepts_miss()` | Deal with a miss itself, as the Comeback Ball does. |

A ball type that steers itself overrides `_physics_process()` and calls `super`, as the Cheater Ball does. A ball type that reacts to an event listens to the ball's signals, as the Goop Ball does on a tier advance.
