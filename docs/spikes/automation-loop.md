# Automation Loop

A design being prototyped. See [Design Docs](../process/design-docs.md).

## Idea

Play survives a miss. After a miss the ball rests on the venue floor and play waits until the player drags it back, so an idle game stops earning at the first miss. Autoplay, once unlocked, plays the rally; this loop covers the serve and the fetch, so play keeps going while the player is away. A ball goblin steals balls left out, which gives looking after them a point.

## Shape

- A ball machine, like a tennis ball machine, sits in the court.
- The player loads the machine by dropping balls on it, any ball they can carry, and can see the balls loaded in it.
- Whenever the court has no live ball, the machine serves the next one.
- The machine keeps its loaded balls between sessions, so a loaded machine serves as soon as the game opens.
- A dog fetches the balls resting on the floor.
- With a machine, the dog loads the balls into it, so nothing needs the player's hands.
- Without a machine, the dog brings the balls back on screen next to Sam, so the player can serve without moving the camera.
- Both are unlocked on the upgrade board, and each has its own nodes.
- The two stand alone and can be unlocked in either order. Together with autoplay they close the loop, and play continues through misses.

| Upgrade | Felt as |
|---|---|
| Machine capacity | The machine runs longer before it needs loading. |
| Serve interval | Less dead time after a miss. |
| Dog speed | Balls come back sooner, before the goblin reaches them. |
| Dog carry | One trip clears several misses. |

## The ball goblin

- The goblin steals any ball that is not on the court, in the Kit or in the machine.
- The Kit and the machine keep balls safe. That is what the Kit is for.
- The player can catch the goblin in the act and keep the ball.
- Stolen balls go to the goblin's cave, a stash the player finds through a hidden menu.
- Later progression can let the goblin raid the machine, answered by a further machine upgrade.
