## The catalog, opened over the venue from the shop shelf, listing each item with its price.

class_name CatalogMenu
extends Control

## Raised when the player presses buy on an item.
signal buy_pressed(definition: CatalogItemDefinition)

const CatalogEntryScene: PackedScene = preload("res://scenes/shop/catalog_entry.tscn")

## The dimmed layer behind the catalog, which closes it when pressed.
@export var backdrop: Control

## The column the item rows sit in.
@export var entry_list: VBoxContainer

## The button in the catalog's header that closes it.
@export var close_button: Button

var _entries: Dictionary[StringName, CatalogEntry] = {}
var _is_purchasing: bool = false


func _ready() -> void:
	visible = false

	for definition: CatalogItemDefinition in CatalogManager.definitions:
		_add_entry(definition)

	close_button.pressed.connect(close)
	backdrop.gui_input.connect(_on_backdrop_input)

	refresh()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()

		get_viewport().set_input_as_handled()


func open() -> void:
	visible = true

	refresh()


func close() -> void:
	visible = false


## Where purchase motes land for `definition`.
func soul_target(definition: CatalogItemDefinition) -> Vector2:
	return _entries[definition.key].soul_target()


## Blocks every buy button while a purchase is under way.
func set_purchasing(is_purchasing: bool) -> void:
	_is_purchasing = is_purchasing

	refresh()


func refresh() -> void:
	for entry: CatalogEntry in _entries.values():
		entry.refresh(_is_purchasing)


func _add_entry(definition: CatalogItemDefinition) -> void:
	var entry: CatalogEntry = CatalogEntryScene.instantiate()

	entry_list.add_child(entry)

	entry.configure(definition)
	entry.buy_pressed.connect(buy_pressed.emit)

	_entries[definition.key] = entry


func _on_backdrop_input(event: InputEvent) -> void:
	var mouse_button: InputEventMouseButton = event as InputEventMouseButton

	if (
		mouse_button != null
		and mouse_button.pressed
		and mouse_button.button_index == MOUSE_BUTTON_LEFT
	):
		close()
