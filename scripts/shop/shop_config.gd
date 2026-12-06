class_name ShopConfig
extends Resource

## How many balls are laid out at once.
@export var display_slots: int

## Fraction of displayed items' total base cost charged for restock after the first free one.
@export var restock_cost_multiplier: float

## How much a ball's price multiplies by for each copy already owned.
@export var copy_price_multiplier: float
