# Venue

The garden the player plays in, what stays on screen over it, and how it is built.

## In the garden

The venue holds the [court](../court/INDEX.md). A new game starts with Sam and one ball. The rest arrives as the player pays for it: [Martha](../partner/INDEX.md) joins the court, and the feeder and the dog stand in the garden.

The player can pan the view left and right, up to the garden's edges.

## On screen

The HUD stays in place as the view pans. The [Kit](../kit/INDEX.md) sits in the bottom-left corner. The scoreboard and the soul board sit at the bottom centre. The buttons sit in the bottom-right corner. A tag rises from the scoreboard when autoplay switches on or off.

The [shop](../shop/INDEX.md) is a table that rises from the bottom edge, beside the buttons.

## How it is built

`scenes/venue.tscn` holds the court, the camera and `InterfaceLayer`, which ignores the camera. The HUD, shop, upgrade menu and settings menu sit on that layer, each in its own scene.

### Adding an item to the garden

An item is an upgrade with a scene. `VenueItemPlacer` puts it in the garden once it is bought. An item that needs the drag controller or another item carries a `PlacementLink`.

### Adding a piece to the HUD

Give the piece a scene of its own and place it in `scenes/hud/hud.tscn`. If it needs something from the venue, `Hud` takes that as an export and passes it to the piece's `setup()`. This happens in `_enter_tree`, because a piece is ready before the HUD is.
