## Sorts soul changes for a playtest recording, holding gains back so each frame logs one total.

class_name PlaytestSoulTally
extends RefCounted

const GAIN_EVENT := "soul_gain"

## Soul moved by the change last registered.
var points := 0

var _balance := 0
var _total_earned := 0
var _held_points := 0
var _held_landings := 0
var _held_balance := 0


## Sets the totals the next change is measured from and drops any held gain.
func reset(balance: int, total_earned: int) -> void:
	_balance = balance
	_total_earned = total_earned
	_held_points = 0
	_held_landings = 0


## Returns the event to log now, or an empty string when nothing changed or the gain is held.
func register(balance: int, total_earned: int) -> String:
	if balance == _balance and total_earned == _total_earned:
		return ""

	var event := _classify(balance, total_earned)
	var earned: int = total_earned - _total_earned

	points = earned if event == GAIN_EVENT else absi(balance - _balance)
	_balance = balance
	_total_earned = total_earned

	if event != GAIN_EVENT:
		return event

	_held_points += earned
	_held_landings += 1
	_held_balance = balance

	return ""


## Returns and clears the held gains as one row's detail, or an empty string when none are held.
func take_gain() -> String:
	if _held_landings == 0:
		return ""

	var detail := (
		"points=%d landings=%d balance_after=%d" % [_held_points, _held_landings, _held_balance]
	)

	_held_points = 0
	_held_landings = 0

	return detail


func _classify(balance: int, total_earned: int) -> String:
	if total_earned > _total_earned:
		return GAIN_EVENT

	if total_earned < _total_earned:
		return "soul_reset"

	if balance < _balance:
		return "soul_spend"

	return "soul_refund"
