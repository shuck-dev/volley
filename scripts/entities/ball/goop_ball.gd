## A ball that splits off a temporary child on each tier advance.

class_name GoopBall
extends Ball

const MERGE_GRACE_SECONDS: float = 0.5

var goop_ball_child: PackedScene = load("res://scenes/balls/goop_ball_child.tscn")

var _merge_grace_seconds_left: float = 0.0


func _ready() -> void:
	super._ready()

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)

	if _merge_grace_seconds_left > 0.0:
		_merge_grace_seconds_left -= delta


func _on_tier_advanced(_ball: Ball, _tier: int) -> void:
	_merge_grace_seconds_left = MERGE_GRACE_SECONDS

	var spawn_velocity: Vector2 = linear_velocity.bounce(linear_velocity.orthogonal().normalized())
	_spawn_child.call_deferred(spawn_velocity)


func _spawn_child(spawn_velocity: Vector2) -> void:
	var child: GoopBall = BallTracker.spawn_temporary(
		goop_ball_child, global_position, spawn_velocity
	)

	child._merge_grace_seconds_left = MERGE_GRACE_SECONDS


func _on_body_entered(body: Node) -> void:
	if freeze:
		return

	var other := body as GoopBall

	if other == null:
		return

	_merge(other)


func _merge(other: GoopBall) -> void:
	if not is_temporary or other.is_temporary:
		return

	if _merge_grace_seconds_left > 0.0:
		return

	BallTracker.free_temporary.call_deferred(self)
