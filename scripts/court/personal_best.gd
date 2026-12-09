## The best rally so far, shown once its readout upgrade is owned, with a tag the first time a rally beats it.

extends UpgradeReadout

@export var court: Court

## The tag that pops out of the bar when the player sets a new best.
@export var tag: BarTag

var _known_best: int = 0
var _announced_this_rally: bool = false


func _ready() -> void:
	court.personal_volley_best_changed.connect(_on_personal_volley_best_changed)
	court.volley_count_changed.connect(_on_volley_count_changed)

	# The bar sits after the court in the venue, so the court's opening emit has already passed.
	_known_best = SaveManager.records.personal_volley_best
	display.value = _known_best


func _on_personal_volley_best_changed(best: int) -> void:
	display.value = best

	if best > _known_best and visible and not _announced_this_rally:
		_announced_this_rally = true
		tag.pop("New best", self)

	_known_best = best


func _on_volley_count_changed(count: int) -> void:
	if count == 0:
		_announced_this_rally = false
