extends UpgradeReadout


func _ready() -> void:
	super()
	EconomyManager.soul_balance_changed.connect(_on_soul_balance_changed)
	_on_soul_balance_changed(EconomyManager.get_soul_balance())


func _on_soul_balance_changed(soul_balance: int) -> void:
	text = "Soul: %d" % soul_balance
