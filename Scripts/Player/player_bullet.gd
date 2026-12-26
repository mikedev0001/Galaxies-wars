
extends Area2D

@export var speed: float = 1400.0
@export var damage: float = 25.0
@export var lifetime: float = 2.0

var direction: Vector2 = Vector2.UP
var remaining_lifetime: float = 0.0

var hit_something: bool = false


func _ready() -> void:
	remaining_lifetime = lifetime
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if hit_something:
		return

	global_position += direction * speed * delta

	remaining_lifetime -= delta

	if remaining_lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if hit_something:
		return

	# Ignore the player.
	if body.is_in_group("player"):
		return

	# Damage Crimson fighters.
	if body.is_in_group("crimson_fighters"):
		if body.has_method("take_damage"):
			hit_something = true
			body.take_damage(damage)
			queue_free()
		return

	# Damage interception ships.
	if body.is_in_group("interception_ships"):
		if body.has_method("take_damage"):
			hit_something = true
			body.take_damage(damage)
			queue_free()
		return

	# Damage enemy motherships.
	if body.is_in_group("enemy_motherships"):
		if body.has_method("take_damage"):
			hit_something = true
			body.take_damage(damage)
			queue_free()
