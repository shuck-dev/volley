## An area that reports a press on it as a grab.

class_name GrabArea
extends Area2D

## Emitted a physics tick after a left press on the area, with where the press was in the world.
signal grabbed(press_position: Vector2)

static var debug_visible: bool = false

## The circle a press must land in.
@export var collision_shape: CollisionShape2D

## Scales the authored radius up to the grab circle's radius.
@export_range(1.0, 5.0, 0.01) var hitbox_inflation: float = 2.4


func _ready() -> void:
	add_to_group(&"grab_areas")

	if not input_event.is_connected(_on_input_event):
		input_event.connect(_on_input_event)


func _draw() -> void:
	if not GrabArea.debug_visible:
		return

	var circle: CircleShape2D = collision_shape.shape as CircleShape2D

	if circle == null:
		return

	draw_arc(Vector2.ZERO, circle.radius, 0.0, TAU, 32, Color.YELLOW, 1.5, true)


## Shows or hides the debug drawing of every grab area in the tree.
static func set_debug_visible(value: bool, tree: SceneTree) -> void:
	debug_visible = value

	if tree != null:
		tree.call_group(&"grab_areas", "queue_redraw")


## Every pickable grab area in [param world] whose shape holds [param point].
static func pickable_at(world: World2D, point: Vector2) -> Array[GrabArea]:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var hit_areas: Array[GrabArea] = []

	for hit: Dictionary in world.direct_space_state.intersect_point(query):
		var collider: Object = hit["collider"]
		var grab_area := collider as GrabArea

		if grab_area != null and grab_area.input_pickable:
			hit_areas.append(grab_area)

	return hit_areas


## Sizes the grab circle from [param sprite]'s drawn size, unchanged when it has no texture.
func fit_to(sprite: Sprite2D) -> void:
	var circle: CircleShape2D = collision_shape.shape as CircleShape2D

	if circle == null or sprite == null or sprite.texture == null:
		return

	var drawn_radius: float = _drawn_radius(sprite)

	if drawn_radius <= 0.0:
		return

	# Duplicated so per-instance inflation leaves the shared shape alone.
	var local_circle: CircleShape2D = circle.duplicate() as CircleShape2D
	local_circle.radius = drawn_radius * hitbox_inflation
	collision_shape.shape = local_circle


## Whether a cursor moving from [param from] to [param to] touches the area while it is pickable.
func is_crossed_by(from: Vector2, to: Vector2) -> bool:
	var circle: CircleShape2D = collision_shape.shape as CircleShape2D

	if not input_pickable or circle == null:
		return false

	var centre: Vector2 = collision_shape.global_position
	var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(centre, from, to)

	return nearest.distance_to(centre) <= circle.radius


## Turns presses on the area on or off.
func set_grabbable(is_grabbable: bool) -> void:
	input_pickable = is_grabbable


# Measures the sprite, not the physics shape, so the grab circle scales with what the player sees.
func _drawn_radius(sprite: Sprite2D) -> float:
	var texture_size: Vector2 = sprite.texture.get_size()
	var max_axis: float = maxf(texture_size.x, texture_size.y)
	var max_scale: float = maxf(absf(sprite.scale.x), absf(sprite.scale.y))

	return (max_axis * 0.5) * maxf(max_scale, 0.001)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	var mouse_button := event as InputEventMouseButton

	if mouse_button == null:
		return

	if mouse_button.button_index != MOUSE_BUTTON_LEFT:
		return

	if not mouse_button.pressed:
		return

	grabbed.emit(get_canvas_transform().affine_inverse() * mouse_button.position)
