extends Node

## Raised once an item is paid for, so the court can place it.
signal item_bought(definition: CatalogItemDefinition)

const _DEFINITION_PATHS: Array[String] = [
	"res://resources/catalog/placeholder_crate.tres",
]

var definitions: Array[CatalogItemDefinition] = []


func _ready() -> void:
	for path: String in _DEFINITION_PATHS:
		var definition: CatalogItemDefinition = load(path)
		definitions.append(definition)


func is_bought(key: StringName) -> bool:
	return SaveManager.catalog.bought.has(key)


## The bought items, in catalog order.
func bought_definitions() -> Array[CatalogItemDefinition]:
	var bought: Array[CatalogItemDefinition] = []

	for definition: CatalogItemDefinition in definitions:
		if is_bought(definition.key):
			bought.append(definition)

	return bought


## Records `definition` as owned once its soul has been paid.
func record_bought(definition: CatalogItemDefinition) -> void:
	if is_bought(definition.key):
		return

	SaveManager.catalog.bought.append(definition.key)

	item_bought.emit(definition)

	SaveManager.save()
