## The best rally so far, shown once its readout upgrade is owned, with a tag when it is beaten.

extends UpgradeReadout

@export var court: Court

## The tag that pops out of the bar when the player sets a new best.
@export var tag: BarTag

var _known_best: int = 0


func _ready() -> void:
	court.personal_volley_best_changed.connect(_on_personal_volley_best_changed)

	# The bar sits after the court in the venue, so the court's opening emit has already passed.
	_known_best = SaveManager.records.personal_volley_best
	display.value = _known_best


func _on_personal_volley_best_changed(best: int) -> void:
	display.value = best

	if best > _known_best:
		tag.pop("New best", self)

	_known_best = best
