
extends Node2D

# ============================================================
# CRIMSON FIGHTER - INDEPENDENT WEAPON SYSTEM
# Existing player bullet scene. No bullet script modifications.
# ============================================================

@export_group("Projectile")
@export var bullet_scene: PackedScene = preload(
	"res://Scenes/Player/bullet.tscn"
)
@export var bullet_speed: float = 1400.0
@export var bullet_damage: float = 4.0
@export var bullet_lifetime: float = 2.0

@export_group("Firing")
@export var firing_range: float = 500.0
@export var shot_interval: float = 1.0
@export var shots_per_burst: int = 4
@export var reload_duration: float = 4.0
@export var initial_delay_max: float = 1.5

@export_group("Muzzles")
@export var muzzle_left_front: Marker2D
@export var muzzle_left_rear: Marker2D
@export var muzzle_right_front: Marker2D
@export var muzzle_right_rear: Marker2D

var fighter: CharacterBody2D
var player: Node2D

var muzzles: Array[Marker2D] = []

var shot_index: int = 0
var shot_timer: float = 0.0
var reload_timer: float = 0.0
var initial_delay: float = 0.0
var is_reloading: bool = false

var diagnostic_timer: float = 0.0


func _ready() -> void:
	fighter = get_parent() as CharacterBody2D

	if muzzle_left_front == null:
		muzzle_left_front = get_node_or_null("MuzzleLeftFront") as Marker2D
	if muzzle_left_rear == null:
		muzzle_left_rear = get_node_or_null("MuzzleLeftRear") as Marker2D
	if muzzle_right_front == null:
		muzzle_right_front = get_node_or_null("MuzzleRightFront") as Marker2D
	if muzzle_right_rear == null:
		muzzle_right_rear = get_node_or_null("MuzzleRightRear") as Marker2D

	muzzles = [
		muzzle_left_front,
		muzzle_left_rear,
		muzzle_right_front,
		muzzle_right_rear
	]

	if fighter == null:
		push_error("WEAPON: Fighter parent not found.")
		set_process(false)
		return

	if bullet_scene == null:
		push_error("WEAPON: Bullet scene missing.")
		set_process(false)
		return

	for i in range(muzzles.size()):
		if muzzles[i] == null:
			push_error("WEAPON: Missing muzzle index " + str(i))

	find_player()

	initial_delay = randf_range(0.0, initial_delay_max)

	print("WEAPON INITIALIZED: ", fighter.name)


func _process(delta: float) -> void:
	if not is_instance_valid(fighter):
		return

	if not is_instance_valid(player):
		find_player()

	if not is_instance_valid(player):
		return

	var distance: float = fighter.global_position.distance_to(
		player.global_position
	)

	# Diagnostic message every 2 seconds.
	diagnostic_timer -= delta

	if diagnostic_timer <= 0.0:
		diagnostic_timer = 2.0
		print(
			"WEAPON CHECK: ",
			fighter.name,
			" | Distance: ",
			roundi(distance),
			" | In range: ",
			distance <= firing_range
		)

	if distance > firing_range:
		return

	if initial_delay > 0.0:
		initial_delay -= delta
		return

	if is_reloading:
		reload_timer -= delta

		if reload_timer <= 0.0:
			is_reloading = false
			shot_index = 0
			shot_timer = 0.0
			print("WEAPON RELOADED: ", fighter.name)

		return

	shot_timer -= delta

	if shot_timer <= 0.0:
		fire_next_shot()


func find_player() -> void:
	player = get_tree().get_first_node_in_group("player") as Node2D

	if is_instance_valid(player):
		print("WEAPON PLAYER FOUND: ", player.name)


func fire_next_shot() -> void:
	if shot_index >= shots_per_burst:
		start_reload()
		return

	if shot_index >= muzzles.size():
		push_error("WEAPON: No muzzle available.")
		start_reload()
		return

	var muzzle: Marker2D = muzzles[shot_index]

	if not is_instance_valid(muzzle):
		push_error("WEAPON: Invalid muzzle: " + str(shot_index))
		shot_timer = shot_interval
		shot_index += 1
		return

	var direction: Vector2 = (
		player.global_position - muzzle.global_position
	).normalized()

	if spawn_bullet(muzzle, direction):
		print(
			"WEAPON FIRED: ",
			fighter.name,
			" | Barrel: ",
			shot_index + 1
		)

		shot_index += 1

		if shot_index >= shots_per_burst:
			start_reload()
		else:
			shot_timer = shot_interval
	else:
		shot_timer = 0.25


func spawn_bullet(
	muzzle: Marker2D,
	direction: Vector2
) -> bool:
	var bullet_instance: Node = bullet_scene.instantiate()

	if not bullet_instance is Area2D:
		bullet_instance.free()
		push_error("WEAPON: Bullet root is not Area2D.")
		return false

	var bullet: Area2D = bullet_instance as Area2D

	# Use the existing bullet's exported variables.
	bullet.set("direction", direction)
	bullet.set("speed", bullet_speed)
	bullet.set("damage", bullet_damage)
	bullet.set("lifetime", bullet_lifetime)

	# Configure collision detection against the player.
	if player is CollisionObject2D:
		var player_collision: CollisionObject2D = player as CollisionObject2D
		bullet.collision_mask = player_collision.collision_layer
	else:
		bullet.free()
		return false

	var scene: Node = get_tree().current_scene

	if scene == null:
		bullet.free()
		return false

	scene.add_child(bullet)

	bullet.global_position = muzzle.global_position
	bullet.global_rotation = direction.angle()

	# The original bullet ignores the player.
	# This additional callback handles enemy damage.
	bullet.body_entered.connect(
		_on_bullet_hit_player.bind(bullet)
	)

	return true


func _on_bullet_hit_player(body: Node2D, bullet: Area2D) -> void:
	if not is_instance_valid(bullet):
		return

	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(bullet_damage)

		print("ENEMY BULLET HIT PLAYER")
		bullet.queue_free()


func start_reload() -> void:
	is_reloading = true
	reload_timer = reload_duration
	shot_index = 0
	shot_timer = 0.0

	print("WEAPON RELOADING: ", fighter.name)
