## A big piece of kit sold once from the catalog and placed in the court when bought.

class_name CatalogItemDefinition
extends Resource

## Identifies the item in saves.
@export var key: StringName

## The item's name as the player reads it.
@export var display_name: String

## The item's picture in the catalog.
@export var icon: Texture2D

## Soul the item costs.
@export var price: int

## The scene placed in the court once the item is bought.
@export var scene: PackedScene
