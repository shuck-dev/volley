# Automation Loop

A design being prototyped. See [Design Docs](../process/design-docs.md).

## Idea

Play survives a miss. After a miss the ball rests on the venue floor and play waits until the player drags it back, so an idle game stops earning at the first miss. Autoplay, once unlocked, plays the rally; this loop covers the serve and the fetch, so play keeps going while the player is away.

## Shape

- A feeder, like a pitching machine's ball feeder, sits in the court.
- The player loads the feeder by dropping balls on it, any ball they can carry, and can see the balls loaded in it.
- Whenever the court has no live ball, the feeder serves the next one.
- The feeder keeps its loaded balls between sessions, so a loaded feeder serves as soon as the game opens.
- A dog fetches the balls resting on the floor.
- With a feeder, the dog loads the balls into it, so nothing needs the player's hands.
- Without a feeder, the dog brings the balls back on screen next to Sam, so the player can serve without moving the camera.
- Both are bought from the catalog at the shop. Their upgrades are nodes on the upgrade board.
- The two stand alone and can be bought in either order. Together with autoplay they close the loop, and play continues through misses.

| Upgrade | Felt as |
|---|---|
| Capacity | The feeder runs longer before it needs loading. |
| Feed rate | Less dead time after a miss. |
| Dog speed | Balls come back sooner. |
| Dog carry | One trip clears several misses. |
