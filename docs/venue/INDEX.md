# Venue

The garden the player plays in, what stays on screen over it, and how it is built.

## In the garden

The venue holds the [court](../court/INDEX.md). A new game starts with [Sam](../characters/protagonist.md) and one ball. The rest arrives when the player pays for it: [Martha](../partner/INDEX.md) joins the court, and the feeder and the dog stand in the garden.

The player can pan the view left and right, up to the garden's edges.

## On screen

The HUD stays in place as the view pans. The [Kit](../kit/INDEX.md) sits in the bottom-left corner. The soul board sits at the bottom centre, and the scoreboard joins it once bought. The buttons sit in the bottom-right corner, where the Helping Hand and shop buttons appear once bought. The settings cog sits in the top-right corner.

While Helping Hand is on, Sam and the glove that stands in for the cursor each wear a halo. Both halos fade out when the player turns Helping Hand off.

If the player leaves the mouse unused for a while, then the glove fades until the mouse is used again. The glove stays while the player holds a ball or a button.

When a rally passes the largest number the scoreboard holds, the scoreboard shows all nines.

The [shop](../shop/INDEX.md) is a table that rises from the bottom edge, beside the buttons.

## How it is built

`scenes/venue.tscn` holds the court, the camera and `InterfaceLayer`, which ignores the camera. The HUD, shop, upgrade menu and settings menu sit on that layer, each in its own scene.

### Adding an item to the garden

An item is an upgrade with a scene, and it needs its line in `UpgradeManager`'s list. `VenueItemPlacer` puts it in the garden once it is bought. An item that needs the drag controller, the court's centre or another item carries a `PlacementLink` as a direct child.

### Adding a piece to the HUD

Give the piece a scene of its own and place it in `scenes/hud/hud.tscn`. If it needs something from the venue, give `Hud` an export for the piece and one for that thing. `venue.tscn` sets the second, and `Hud` passes it to the piece's `setup()`. This happens in `_enter_tree`, because a piece is ready before the HUD is.
