
extends Node2D

# ============================================================
# GALACTIC FRONTIER - CRIMSON SQUADRON SPAWNER
# Random world spawning around the player.
# ============================================================

@export_group("References")
@export var squadron_scene: PackedScene
@export var player_path: NodePath

@export_group("Spawning")
@export var maximum_squadrons: int = 4
@export var minimum_spawn_distance: float = 2500.0
@export var maximum_spawn_distance: float = 5000.0
@export var initial_spawn_delay: float = 3.0
@export var respawn_delay: float = 12.0

@export_group("Spawn Safety")
@export var minimum_spawn_separation: float = 1200.0
@export var spawn_attempts: int = 20

var player: Node2D
var active_squadrons: Array[Node2D] = []

var spawn_timer: float = 0.0
var initial_spawn_done: bool = false


func _ready() -> void:
	randomize()

	if squadron_scene == null:
		push_error("CRIMSON SPAWNER: Squadron scene is missing.")
		set_process(false)
		return

	find_player()

	spawn_timer = initial_spawn_delay


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		find_player()

	if not is_instance_valid(player):
		return

	cleanup_squadrons()

	if active_squadrons.size() >= maximum_squadrons:
		spawn_timer = respawn_delay
		return

	spawn_timer -= delta

	if spawn_timer <= 0.0:
		if spawn_squadron():
			initial_spawn_done = true
			spawn_timer = respawn_delay
		else:
			spawn_timer = 3.0


# ============================================================
# PLAYER
# ============================================================

func find_player() -> void:
	if not player_path.is_empty():
		player = get_node_or_null(player_path) as Node2D

	if not is_instance_valid(player):
		var players: Array[Node] = get_tree().get_nodes_in_group("player")

		if not players.is_empty():
			player = players[0] as Node2D


# ============================================================
# SPAWNING
# ============================================================

func spawn_squadron() -> bool:
	var spawn_position: Vector2 = get_random_spawn_position()

	if spawn_position == Vector2.INF:
		push_warning("CRIMSON SPAWNER: Could not find a safe spawn position.")
		return false

	var squadron_instance: Node = squadron_scene.instantiate()

	if not squadron_instance is Node2D:
		squadron_instance.free()
		push_error("CRIMSON SPAWNER: Squadron root must be Node2D.")
		return false

	var squadron: Node2D = squadron_instance as Node2D

	get_tree().current_scene.add_child(squadron)
	squadron.global_position = spawn_position

	active_squadrons.append(squadron)

	print(
		"CRIMSON SQUADRON SPAWNED | Position: ",
		spawn_position,
		" | Active: ",
		active_squadrons.size()
	)

	return true


func get_random_spawn_position() -> Vector2:
	for attempt in range(spawn_attempts):
		var angle: float = randf_range(0.0, TAU)

		var distance: float = randf_range(
			minimum_spawn_distance,
			maximum_spawn_distance
		)

		var candidate: Vector2 = (
			player.global_position
			+ Vector2.RIGHT.rotated(angle) * distance
		)

		if is_position_separated(candidate):
			return candidate

	return Vector2.INF


func is_position_separated(position: Vector2) -> bool:
	for squadron in active_squadrons:
		if not is_instance_valid(squadron):
			continue

		if squadron.global_position.distance_to(position) < minimum_spawn_separation:
			return false

	return true


# ============================================================
# CLEANUP
# ============================================================

func cleanup_squadrons() -> void:
	for i in range(active_squadrons.size() - 1, -1, -1):
		if not is_instance_valid(active_squadrons[i]):
			active_squadrons.remove_at(i)
