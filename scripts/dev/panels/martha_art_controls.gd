## The dev menu's panel for fitting Martha's sprite to the court against the old one.

class_name MarthaArtControls
extends VBoxContainer

const MARTHA_KEY := &"martha"
const STANDING_ANIMATION := &"ready_grounded"

# The ground ray reads as touching only once its tip is inside the floor.
const FLOOR_OVERLAP := 1.0

## The old sprite, to compare with the one on court.
@export var onion_skin_scene: PackedScene

@export_group("Sprites Shown")
## Shows the sprite in the game alone.
@export var in_game_button: Button

## Shows the old sprite see-through over the one in the game.
@export var both_button: Button

## Shows the old sprite alone, in its own colours.
@export var old_button: Button

@export_group("Controls")
## Sets the scale of the sprite on court.
@export var scale_slider: HSlider

## The scale as a number, on the same value as the slider.
@export var scale_box: SpinBox

## Returns the scale and the ground ray to what the game ships with.
@export var reset_button: Button

@export_group("Readout")
## Both drawn sizes and the ground ray's height.
@export var readout: Label

var _martha: Paddle
var _onion_skin: OnionSkinOverlay
var _shipped_scale := 1.0
var _shipped_ray_y := 0.0
var _drawn_bounds := DrawnBounds.new()


func _ready() -> void:
	# Sharing keeps the slider and the number box on one value.
	scale_slider.share(scale_box)

	in_game_button.button_group.pressed.connect(_show_sprites.unbind(1))
	scale_slider.value_changed.connect(_on_scale_changed)
	reset_button.pressed.connect(_on_reset_pressed)

	_refresh_controls()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_refresh_readout()


## Sets the partner on court, with a [code]null[/code] paddle for none, and works on Martha alone.
func set_partner(partner: Paddle, partner_key: StringName) -> void:
	if is_instance_valid(_onion_skin):
		_onion_skin.queue_free()

	_onion_skin = null
	_martha = partner if partner_key == MARTHA_KEY else null

	if _martha != null:
		_shipped_scale = _martha.sprite.scale.y
		_shipped_ray_y = _martha.ground_ray.position.y
		scale_slider.value = _shipped_scale

		_add_onion_skin()

	_refresh_controls()


func _add_onion_skin() -> void:
	_onion_skin = onion_skin_scene.instantiate()
	_onion_skin.character = _martha.sprite
	_onion_skin.drawn_bounds = _drawn_bounds

	_martha.add_child(_onion_skin)

	_onion_skin.match_character()
	_show_sprites()


func _show_sprites() -> void:
	_martha.sprite.visible = not old_button.button_pressed
	_onion_skin.visible = not in_game_button.button_pressed
	_onion_skin.set_see_through(both_button.button_pressed)


func _refresh_controls() -> void:
	var is_missing: bool = _martha == null

	in_game_button.disabled = is_missing
	both_button.disabled = is_missing
	old_button.disabled = is_missing
	scale_slider.editable = not is_missing
	scale_box.editable = not is_missing
	reset_button.disabled = is_missing

	_refresh_readout()


func _refresh_readout() -> void:
	if _martha == null:
		readout.text = "Martha is not on court"

		return

	var game_size: Vector2 = _drawn_bounds.measure_shown(_martha.sprite).size
	var old_size: Vector2 = _drawn_bounds.measure_shown(_onion_skin).size

	readout.text = (
		"In game %.0f x %.0f px\nOld %.0f x %.0f px\nGround ray y %.1f"
		% [game_size.x, game_size.y, old_size.x, old_size.y, _martha.ground_ray.position.y]
	)


# The ground ray sets how high Martha stands, so a new scale moves it to keep the feet on the floor.
func _stand_on_floor() -> void:
	var feet_y: float = _drawn_bounds.measure(_martha.sprite, STANDING_ANIMATION, 0).end.y
	var ray: RayCast2D = _martha.ground_ray

	_move_ground_ray(feet_y - SizeGhostOverlay.FEET_BELOW_RAY - ray.target_position.y)


func _move_ground_ray(ray_y: float) -> void:
	var was_grounded: bool = _martha.is_grounded()

	_martha.ground_ray.position.y = ray_y

	var standing_y: float = _martha.get_bottom_bound_y() + FLOOR_OVERLAP

	if was_grounded or _martha.global_position.y > standing_y:
		_martha.global_position.y = standing_y


func _on_scale_changed(new_scale: float) -> void:
	if _martha == null or is_equal_approx(new_scale, _martha.sprite.scale.y):
		return

	_martha.sprite.scale = Vector2.ONE * new_scale

	_stand_on_floor()


func _on_reset_pressed() -> void:
	scale_slider.value = _shipped_scale

	_move_ground_ray(_shipped_ray_y)
