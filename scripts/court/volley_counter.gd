## The rally's volleys since the readout was bought, with a digit more per upgrade level.

class_name VolleyCounter
extends UpgradeReadout

@export var court: Court

var _starting_digits := 0


func _ready() -> void:
	_starting_digits = display.digit_count

	court.volley_count_changed.connect(_on_volley_count_changed)
	UpgradeManager.upgrade_level_changed.connect(_fit_digits.unbind(2))

	_fit_digits()


## Returns the number to show after [param shown], once the court's count is [param count].
static func next_shown(shown: int, count: int, is_owned: bool) -> int:
	if count == 0:
		return 0

	return shown + 1 if is_owned else shown


func _fit_digits() -> void:
	var added_digits := roundi(UpgradeManager.get_bonus(UpgradeManager.SCOREBOARD_DIGITS_KEY))

	display.digit_count = _starting_digits + added_digits


func _on_volley_count_changed(count: int) -> void:
	display.value = next_shown(display.value, count, UpgradeManager.is_owned(upgrade_key))
