
extends Node2D

# GALACTIC FRONTIER - MOTHERSHIP ORBITAL DEFENSE

@export_group("Interceptor Loading")
@export_dir var interceptions_folder: String = "res://Enemies/interceptions"
@export_range(1, 30) var ship_count: int = 4

@export_group("Orbital Configuration")
@export var orbit_radius: float = 900.0
@export var orbit_speed: float = 0.15
@export var starting_angle: float = 0.0
@export var clockwise: bool = true

@export_group("Ship Orientation")
# For sprites facing upward, 180 degrees makes them
# face the direction of counterclockwise orbital movement.
@export var facing_offset_degrees: float = 0.0

var available_scenes: Array[PackedScene] = []
var orbiting_ships: Array[Node2D] = []

var current_angle: float = 0.0


func _ready() -> void:
	current_angle = starting_angle

	load_interception_scenes()
	spawn_interception_ships()


func _process(delta: float) -> void:
	var direction: float = -1.0 if clockwise else 1.0

	current_angle = wrapf(
		current_angle + orbit_speed * direction * delta,
		0.0,
		TAU
	)

	update_orbits()


func load_interception_scenes() -> void:
	available_scenes.clear()

	var directory: DirAccess = DirAccess.open(interceptions_folder)

	if directory == null:
		push_error(
			"Could not open interception folder: " +
			interceptions_folder
		)
		return

	directory.list_dir_begin()

	var file_name: String = directory.get_next()

	while file_name != "":
		if not directory.current_is_dir():
			if file_name.ends_with(".tscn"):
				var scene_path: String = interceptions_folder.path_join(file_name)
				var resource: Resource = load(scene_path)

				if resource is PackedScene:
					available_scenes.append(resource as PackedScene)

		file_name = directory.get_next()

	directory.list_dir_end()

	print(
		"ORBITAL DEFENSE: Loaded ",
		available_scenes.size(),
		" interceptor types."
	)


func spawn_interception_ships() -> void:
	if available_scenes.is_empty():
		push_error("ORBITAL DEFENSE: No interceptor scenes found.")
		return

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()

	for i: int in range(ship_count):
		var scene_index: int = rng.randi_range(
			0,
			available_scenes.size() - 1
		)

		var instance: Node = available_scenes[scene_index].instantiate()

		if not instance is Node2D:
			push_error("Interceptor scene root must inherit Node2D.")
			instance.queue_free()
			continue

		var ship: Node2D = instance as Node2D

		add_child(ship)
		orbiting_ships.append(ship)

		var angle: float = (
			TAU * float(i) / float(ship_count)
		)

		ship.position = Vector2.RIGHT.rotated(angle) * orbit_radius


func update_orbits() -> void:
	for i: int in range(orbiting_ships.size()):
		var ship: Node2D = orbiting_ships[i]

		if not is_instance_valid(ship):
			continue

		var angle: float = (
			current_angle +
			TAU * float(i) / float(ship_count)
		)

		var orbital_direction: Vector2 = Vector2.RIGHT.rotated(angle)

		ship.position = orbital_direction * orbit_radius

		ship.rotation = (
			angle + deg_to_rad(facing_offset_degrees)
		)
