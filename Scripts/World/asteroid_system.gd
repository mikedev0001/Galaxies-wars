
extends Node2D

# GALACTIC FRONTIER - PROCEDURAL ASTEROID SYSTEM
# Random generation, circular collisions and radar detection.


@export_group("References")
@export var ship_path: NodePath = NodePath("../PlayerShip")


@export_group("Asteroid Assets")
@export_dir var asteroid_folder: String = "res://Astroids"


@export_group("World Generation")
@export var world_seed: int = 20261221
@export var chunk_size: float = 3000.0
@export_range(1, 5) var render_distance_chunks: int = 2


@export_group("Asteroid Density")
@export_range(1, 40) var min_asteroids_per_chunk: int = 2
@export_range(1, 40) var max_asteroids_per_chunk: int = 10


@export_group("Asteroid Appearance")
@export var min_scale: float = 0.2
@export var max_scale: float = 0.8
@export var random_flip: bool = true


@export_group("Collision")
@export var collision_radius_multiplier: float = 0.40
@export_flags_2d_physics var asteroid_collision_layer: int = 1
@export_flags_2d_physics var asteroid_collision_mask: int = 1


@export_group("Performance")
@export var update_interval: float = 0.5
@export var safe_spawn_radius: float = 350.0


var ship: Node2D = null

var asteroid_textures: Array[Texture2D] = []

var active_chunks: Dictionary = {}

var update_timer: float = 0.0
var warning_shown: bool = false


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	load_asteroid_textures()
	resolve_ship()

	if is_instance_valid(ship):
		update_chunks()


func _process(delta: float) -> void:

	if not is_instance_valid(ship):
		resolve_ship()

		if not is_instance_valid(ship):
			return

	update_timer += delta

	if update_timer >= update_interval:
		update_timer = 0.0
		update_chunks()


# ==========================================
# LOAD ASTEROID TEXTURES
# ==========================================

func load_asteroid_textures() -> void:

	asteroid_textures.clear()

	for i: int in range(1, 71):

		var path: String = "%s/%d.png" % [
			asteroid_folder,
			i
		]

		if not ResourceLoader.exists(path):
			push_warning("Missing asteroid texture: " + path)
			continue

		var texture: Texture2D = load(path) as Texture2D

		if texture != null:
			asteroid_textures.append(texture)

	print(
		"ASTEROID SYSTEM: Loaded %d asteroid textures."
		% asteroid_textures.size()
	)


# ==========================================
# FIND PLAYER SHIP
# ==========================================

func resolve_ship() -> void:

	var node: Node = get_node_or_null(ship_path)

	if node is Node2D:
		ship = node as Node2D
		warning_shown = false

	elif not warning_shown:
		push_warning("Asteroid System: PlayerShip not found.")
		warning_shown = true


# ==========================================
# UPDATE ACTIVE WORLD CHUNKS
# ==========================================

func update_chunks() -> void:

	if asteroid_textures.is_empty():
		return

	var player_chunk: Vector2i = Vector2i(
		floori(ship.global_position.x / chunk_size),
		floori(ship.global_position.y / chunk_size)
	)

	var required_chunks: Dictionary = {}

	for x: int in range(
		player_chunk.x - render_distance_chunks,
		player_chunk.x + render_distance_chunks + 1
	):

		for y: int in range(
			player_chunk.y - render_distance_chunks,
			player_chunk.y + render_distance_chunks + 1
		):

			var chunk_position: Vector2i = Vector2i(x, y)

			required_chunks[chunk_position] = true

			if not active_chunks.has(chunk_position):
				generate_chunk(chunk_position)

	# Remove distant chunks.

	var existing_chunks: Array = active_chunks.keys()

	for chunk_position: Vector2i in existing_chunks:

		if not required_chunks.has(chunk_position):

			var chunk_node: Node2D = active_chunks[chunk_position]

			if is_instance_valid(chunk_node):
				chunk_node.queue_free()

			active_chunks.erase(chunk_position)


# ==========================================
# GENERATE CHUNK
# ==========================================

func generate_chunk(chunk_position: Vector2i) -> void:

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()

	rng.seed = int(hash(Vector3i(
		chunk_position.x,
		chunk_position.y,
		world_seed
	)))

	var chunk: Node2D = Node2D.new()

	chunk.name = "AsteroidChunk_%d_%d" % [
		chunk_position.x,
		chunk_position.y
	]

	add_child(chunk)

	active_chunks[chunk_position] = chunk

	var asteroid_count: int = rng.randi_range(
		min_asteroids_per_chunk,
		max_asteroids_per_chunk
	)

	for i: int in range(asteroid_count):

		var world_position: Vector2 = Vector2(
			float(chunk_position.x) * chunk_size
				+ rng.randf_range(0.0, chunk_size),

			float(chunk_position.y) * chunk_size
				+ rng.randf_range(0.0, chunk_size)
		)

		# Keep the player's initial surroundings clear.

		if world_position.distance_to(ship.global_position) < safe_spawn_radius:
			continue

		create_asteroid(chunk, world_position, rng)


# ==========================================
# CREATE ASTEROID
# ==========================================

func create_asteroid(
	parent: Node2D,
	world_position: Vector2,
	rng: RandomNumberGenerator
) -> void:

	if asteroid_textures.is_empty():
		return

	# Select random texture.

	var texture_index: int = rng.randi_range(
		0,
		asteroid_textures.size() - 1
	)

	var selected_texture: Texture2D = asteroid_textures[texture_index]

	# Random scale.

	var asteroid_scale: float = rng.randf_range(
		min_scale,
		max_scale
	)

	# Create physical body.

	var asteroid_body: StaticBody2D = StaticBody2D.new()

	asteroid_body.name = "Asteroid"

	asteroid_body.position = world_position - parent.global_position

	asteroid_body.collision_layer = asteroid_collision_layer
	asteroid_body.collision_mask = asteroid_collision_mask

	# Passive scanner detection.

	asteroid_body.add_to_group("exploration_objects")

	parent.add_child(asteroid_body)

	# Create visual sprite.

	var sprite: Sprite2D = Sprite2D.new()

	sprite.texture = selected_texture
	sprite.position = Vector2.ZERO

	sprite.scale = Vector2.ONE * asteroid_scale
	sprite.rotation = rng.randf_range(0.0, TAU)

	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	if random_flip:
		sprite.flip_h = rng.randf() < 0.5
		sprite.flip_v = rng.randf() < 0.5

	asteroid_body.add_child(sprite)

	# Create circular collision.

	var collision: CollisionShape2D = CollisionShape2D.new()

	var circle: CircleShape2D = CircleShape2D.new()

	var texture_size: Vector2 = selected_texture.get_size()

	var base_radius: float = maxf(
		texture_size.x,
		texture_size.y
	) * collision_radius_multiplier

	circle.radius = base_radius * asteroid_scale

	collision.shape = circle
	collision.position = Vector2.ZERO

	asteroid_body.add_child(collision)


# ==========================================
# UTILITY
# ==========================================

func get_active_chunk_count() -> int:
	return active_chunks.size()


func get_loaded_asteroid_count() -> int:

	var total: int = 0

	for chunk_value: Variant in active_chunks.values():

		var chunk: Node2D = chunk_value as Node2D

		if is_instance_valid(chunk):
			total += chunk.get_child_count()

	return total
