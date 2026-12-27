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


## The next total to show, one more for a volley while owned and zero once the rally is over.
static func next_shown_count(shown_count: int, court_count: int, is_owned: bool) -> int:
	if court_count == 0:
		return 0

	return shown_count + 1 if is_owned else shown_count


func _fit_digits() -> void:
	var added_digits := roundi(UpgradeManager.get_bonus(UpgradeManager.SCOREBOARD_DIGITS_KEY))

	display.digit_count = _starting_digits + added_digits


func _on_volley_count_changed(court_count: int) -> void:
	var is_owned: bool = UpgradeManager.is_owned(upgrade_key)

	display.value = next_shown_count(display.value, court_count, is_owned)
