extends Node

## Raised once an item is paid for.
signal item_bought(definition: CatalogueItemDefinition)

const FEEDER_KEY: StringName = &"feeder"
const FETCHER_DOG_KEY: StringName = &"dog"

const _DEFINITION_PATHS: Array[String] = [
	"res://resources/catalogue/placeholder_crate.tres",
	"res://resources/catalogue/feeder.tres",
	"res://resources/catalogue/fetcher_dog.tres",
]

var definitions: Array[CatalogueItemDefinition] = []


func _ready() -> void:
	for path: String in _DEFINITION_PATHS:
		var definition: CatalogueItemDefinition = load(path)
		definitions.append(definition)


func is_bought(key: StringName) -> bool:
	return SaveManager.catalogue.is_bought(key)


## The bought items, in catalogue order.
func bought_definitions() -> Array[CatalogueItemDefinition]:
	var bought: Array[CatalogueItemDefinition] = []

	for definition: CatalogueItemDefinition in definitions:
		if is_bought(definition.key):
			bought.append(definition)

	return bought


## Records `definition` as owned once its soul has been paid.
func record_bought(definition: CatalogueItemDefinition) -> void:
	if not SaveManager.catalogue.record_bought(definition.key):
		return

	item_bought.emit(definition)

	SaveManager.save()
