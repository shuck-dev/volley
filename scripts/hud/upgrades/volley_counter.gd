## Shows the volley, and the personal best once that upgrade is owned.

class_name VolleyCounter
extends UpgradeReadout

## The lit face of the personal best's star.
@export var lit_star: CanvasItem

var _volley: Volley
var _starting_digits := 0
var _shown_count := 0
var _is_hovered := false


func _ready() -> void:
	_starting_digits = display.digit_count

	_volley.count_changed.connect(_on_volley_count_changed)
	SaveManager.records.personal_volley_best_changed.connect(_refresh.unbind(1))
	frame.mouse_entered.connect(_set_hovered.bind(true))
	frame.mouse_exited.connect(_set_hovered.bind(false))
	UpgradeManager.upgrade_level_changed.connect(_on_any_upgrade_level_changed.unbind(2))

	_on_any_upgrade_level_changed()


## Takes the volley whose hits the readout counts, before this node is ready.
func setup(volley: Volley) -> void:
	assert(volley != null)

	_volley = volley


## The next total to show, one more for a volley while owned and zero once the rally is over.
static func next_shown_count(shown_count: int, volley_count: int, is_owned: bool) -> int:
	if volley_count == 0:
		return 0

	return shown_count + 1 if is_owned else shown_count


func _fit_digits() -> void:
	var added_digits := roundi(UpgradeManager.get_bonus(UpgradeManager.SCOREBOARD_DIGITS_KEY))

	display.digit_count = _starting_digits + added_digits


func _refresh() -> void:
	var is_best_owned: bool = UpgradeManager.is_owned(UpgradeManager.PERSONAL_BEST_KEY)
	var is_showing_best: bool = is_best_owned and _is_hovered

	display.value = SaveManager.records.personal_volley_best if is_showing_best else _shown_count
	lit_star.visible = is_showing_best or (is_best_owned and _volley.has_beaten_personal_best())


func _set_hovered(is_hovered: bool) -> void:
	_is_hovered = is_hovered

	_refresh()


func _on_any_upgrade_level_changed() -> void:
	_fit_digits()
	_refresh()


func _on_volley_count_changed(volley_count: int) -> void:
	var is_owned: bool = UpgradeManager.is_owned(upgrade_key)

	_shown_count = next_shown_count(_shown_count, volley_count, is_owned)

	_refresh()
