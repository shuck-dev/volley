## The court's volley count, shown once its readout upgrade is owned.

extends UpgradeReadout

@export var court: Court


func _ready() -> void:
	court.volley_count_changed.connect(_on_volley_count_changed)


func _on_volley_count_changed(count: int) -> void:
	value_label.text = str(count)
