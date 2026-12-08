## A big piece of kit sold once from the catalogue and placed in the court when bought.

class_name CatalogueItemDefinition
extends Resource

## Identifies the item in saves.
@export var key: StringName

## The item's name as the player reads it.
@export var display_name: String

## Soul the item costs.
@export var price: int

## The scene placed in the court once the item is bought.
@export var scene: PackedScene
