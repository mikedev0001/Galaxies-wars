extends Node2D

# GALACTIC FRONTIER - ENEMY MOTHERSHIP

@export_group("Identity")
@export var mothership_name: String = "Unknown Carrier"
@export var faction_name: String = "Hostile"

@export_group("Physical Properties")
@export var maximum_health: float = 10000.0
@export var maximum_armor: float = 5000.0

@export_group("Status")
@export var is_stationary: bool = true

var current_health: float = 0.0
var current_armor: float = 0.0

var is_destroyed: bool = false
var is_alerted: bool = false

@onready var ship_sprite: Sprite2D = $ShipSprite
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var orbital_formation: Node2D = $OrbitalFormation
@onready var fighter_hangar: Node2D = $FighterHangar


func _ready() -> void:
	current_health = maximum_health
	current_armor = maximum_armor

	add_to_group("enemy_motherships")

	print("MOTHERSHIP INITIALIZED: ", mothership_name)
	print("Faction: ", faction_name)
	print("Health: ", current_health)
	print("Armor: ", current_armor)


func _physics_process(_delta: float) -> void:
	if is_destroyed:
		return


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
		"MOTHERSHIP HIT | ",
		mothership_name,
		" | Hull: ",
		current_health,
		" | Armor: ",
		current_armor
	)

	if current_health <= 0.0:
		destroy_mothership()


func destroy_mothership() -> void:
	if is_destroyed:
		return

	is_destroyed = true

	print("MOTHERSHIP DESTROYED: ", mothership_name)

	# Stop the orbital formation and hangar systems.
	orbital_formation.process_mode = Node.PROCESS_MODE_DISABLED
	fighter_hangar.process_mode = Node.PROCESS_MODE_DISABLED

	# Disable its collision shape.
	if collision_shape != null:
		collision_shape.set_deferred("disabled", true)

	# Hide the mothership.
	ship_sprite.visible = false


func get_health_percentage() -> float:
	if maximum_health <= 0.0:
		return 0.0

	return current_health / maximum_health * 100.0


func get_armor_percentage() -> float:
	if maximum_armor <= 0.0:
		return 0.0

	return current_armor / maximum_armor * 100.0
