class_name ShopConfig
extends Resource

## How many balls are laid out at once.
@export var display_slots: int

## Gap between neighbouring balls on the shelf.
@export var item_spacing: float

## Height the row of items sits at, relative to the shop's origin.
@export var item_row_height: float

## Fraction of displayed items' total base cost charged for restock after the first free one.
@export var restock_cost_multiplier: float

## How much a ball's price multiplies by for each copy already owned.
@export var copy_price_multiplier: float
