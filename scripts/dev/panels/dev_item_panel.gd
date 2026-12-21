class_name DevItemPanel
extends VBoxContainer

## The shop config ball prices follow, null while no shop is in the tree.
var shop_config: ShopConfig:
	set(value):
		shop_config = value

		if is_node_ready():
			_refresh_buttons()

var _buttons: Dictionary = {}
var _drag := DraggableBehaviour.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_add_header()

	for item in BallManager.items:
		var container := VBoxContainer.new()

		add_child(container)

		var row := HBoxContainer.new()

		container.add_child(row)

		var item_info := Button.new()
		item_info.focus_mode = Control.FOCUS_NONE
		item_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		row.add_child(item_info)

		_buttons[item.key] = item_info

	_refresh_buttons()
	_setup_soul_controls()

	BallManager.item_level_changed.connect(_refresh_buttons.unbind(1))
	EconomyManager.soul_balance_changed.connect(_refresh_buttons.unbind(1))


func _gui_input(event: InputEvent) -> void:
	if _drag.try_start(self, event):
		accept_event()


func _input(event: InputEvent) -> void:
	if _drag.update(self, event):
		get_viewport().set_input_as_handled()


func _draw() -> void:
	pass


func _refresh_buttons() -> void:
	for item in BallManager.items:
		if not _buttons.has(item.key):
			continue

		var button: Button = _buttons[item.key]
		var level := BallManager.get_level(item.key)
		var cost_text := "-"

		if shop_config != null:
			cost_text = str(ShopPricing.price_for(item, shop_config))

		button.text = "%s Lv%d [%s Soul]" % [item.display_name, level, cost_text]


func _setup_soul_controls() -> void:
	var row := HBoxContainer.new()

	add_child(row)

	var soul_input := SpinBox.new()
	soul_input.value = 100
	soul_input.min_value = 1
	soul_input.max_value = 10000
	soul_input.step = 10
	soul_input.focus_mode = Control.FOCUS_NONE
	soul_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	row.add_child(soul_input)

	var add_soul_button := Button.new()
	add_soul_button.text = "Add Soul"
	add_soul_button.focus_mode = Control.FOCUS_NONE
	add_soul_button.pressed.connect(_on_add_soul_pressed.bind(soul_input))

	row.add_child(add_soul_button)

	var remove_soul_button := Button.new()
	remove_soul_button.text = "Remove Soul"
	remove_soul_button.focus_mode = Control.FOCUS_NONE
	remove_soul_button.pressed.connect(_on_remove_soul_pressed.bind(soul_input))

	row.add_child(remove_soul_button)


func _on_add_soul_pressed(input: SpinBox) -> void:
	EconomyManager.add_soul(int(input.value))


func _on_remove_soul_pressed(input: SpinBox) -> void:
	EconomyManager.subtract_soul(int(input.value))


func _add_header() -> void:
	return
