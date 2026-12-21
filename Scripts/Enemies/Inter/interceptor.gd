extends CharacterBody2D

# GALACTIC FRONTIER - INTERCEPTOR

@export_group("Identity")
@export var ship_name: String = "Interceptor"
@export var ship_class: String = "Escort"

@export_group("Physical Properties")
@export var maximum_health: float = 250.0
@export var maximum_armor: float = 100.0

var current_health: float = 0.0
var current_armor: float = 0.0
var is_destroyed: bool = false


func _ready() -> void:
	current_health = maximum_health
	current_armor = maximum_armor

	add_to_group("interception_ships")

	print("INTERCEPTOR INITIALIZED: ", ship_name)
	print("Class: ", ship_class)


func take_damage(damage: float) -> void:
	if is_destroyed or damage <= 0.0:
		return

	var remaining_damage: float = damage

	# Armor absorbs damage first.
	if current_armor > 0.0:
		var absorbed: float = minf(current_armor, remaining_damage)
		current_armor -= absorbed
		remaining_damage -= absorbed

	# Remaining damage affects hull.
	if remaining_damage > 0.0:
		current_health -= remaining_damage

	current_health = maxf(current_health, 0.0)

	print(
		"INTERCEPTOR HIT | ",
		ship_name,
		" | Hull: ",
		current_health,
		" | Armor: ",
		current_armor
	)

	if current_health <= 0.0:
		destroy_ship()


func destroy_ship() -> void:
	if is_destroyed:
		return

	is_destroyed = true

	print("INTERCEPTOR DESTROYED: ", ship_name)

	queue_free()


func get_health_percentage() -> float:
	if maximum_health <= 0.0:
		return 0.0

	return current_health / maximum_health * 100.0


func get_armor_percentage() -> float:
	if maximum_armor <= 0.0:
		return 0.0

	return current_armor / maximum_armor * 100.0