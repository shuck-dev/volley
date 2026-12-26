# Kit

The staging area where the player keeps balls they are not currently playing with.

## What the player does

The kit floats in the bottom-left corner of the screen. It starts with no slots and stays hidden until the player buys the Kit Size upgrade, which adds one slot per level, up to five. The player drags a ball into a slot to set it aside, and drags it back out to bring it into play. A slot holds one ball, and dropping onto an occupied slot is refused rather than swapping.

A ball in the kit is out of play but still owned. The kit is the tidy option; a ball can also be left lying in the venue where the player dropped it.

## How it is built

`scripts/items/kit/ball_kit.gd` builds the slots and refreshes them from `BallManager`, redrawing whenever `state_changed` fires or the Kit Size level changes. `scripts/items/kit/kit_slot.gd` is the individual slot and owns whether it accepts a given ball.

The slot count comes from the `kit_size` upgrade (`resources/upgrades/kit/kit_size.tres`, which requires Movement Speed). The kit reads its capacity from `UpgradeManager` and adds or removes slots to match the bought count whenever that upgrade's level changes. It hides itself while it has no slots, and keeps its left edge fixed and grows rightward as slots are added. Whenever the slots resync (on load, on a Kit Size purchase, and when the save is cleared), any ball sitting in a slot the player has not bought goes loose in the venue via `BallManager.mark_loose_in_venue`, because stored balls show nowhere.

Placement lives on `BallManager`, not on the kit: `Placement.Location.IN_KIT` alongside `STORED`, `ON_COURT`, and `LOOSE_IN_VENUE`. `add_to_kit` puts a ball in a slot, and the slot index is recorded per ball so a kitted ball keeps its place. A ball leaves the kit when the player places it elsewhere, on the court, in the feeder or loose in the venue.

While a ball is being dragged the kit hides that ball's icon, so the player sees the one they are holding rather than two of the same thing.
