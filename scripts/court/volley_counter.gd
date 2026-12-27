## The rally's volleys since the readout was bought, with a digit more per upgrade level.

extends UpgradeReadout

@export var court: Court

var _starting_digits := 0


func _ready() -> void:
	_starting_digits = display.digit_count

	court.volley_count_changed.connect(_on_volley_count_changed)
	UpgradeManager.upgrade_level_changed.connect(_fit_digits.unbind(2))

	_fit_digits()


func _fit_digits() -> void:
	var added_digits := roundi(UpgradeManager.get_bonus(UpgradeManager.SCOREBOARD_DIGITS_KEY))

	display.digit_count = _starting_digits + added_digits


func _on_volley_count_changed(count: int) -> void:
	if count == 0:
		display.value = 0
	elif UpgradeManager.is_owned(upgrade_key):
		display.value += 1
