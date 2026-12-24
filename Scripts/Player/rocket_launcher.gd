
extends Node2D

# ============================================================
# GALACTIC FRONTIER - ROCKET LAUNCHER
# ============================================================


@export_group("Projectile")
@export var rocket_scene: PackedScene
@export var rocket_speed: float = 850.0
@export var rocket_damage: float = 100.0

@export_group("Reload")
@export var reload_duration: float = 1.0

@export_group("Visuals")
@export var art_rotation_degrees: float = -90.0


@onready var loaded_variant: Sprite2D = $LoadedVariant
@onready var empty_variant: Sprite2D = $EmptyVariant
@onready var launch_point: Marker2D = $LaunchPoint


var launcher_installed: bool = false
var weapon_active: bool = false

var is_reloading: bool = false
var reload_timer: float = 0.0


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	loaded_variant.rotation_degrees = art_rotation_degrees
	empty_variant.rotation_degrees = art_rotation_degrees

	if not Economy.inventory_changed.is_connected(_on_inventory_changed):
		Economy.inventory_changed.connect(_on_inventory_changed)

	set_launcher_installed(Economy.has_rocket_launcher())


# ============================================================
# INSTALLATION
# ============================================================

func set_launcher_installed(installed: bool) -> void:
	launcher_installed = installed

	visible = installed

	if not installed:
		weapon_active = false
		is_reloading = false
		reload_timer = 0.0

	update_visual_state()


func set_weapon_active(active: bool) -> void:
	weapon_active = active and launcher_installed


# ============================================================
# INVENTORY
# ============================================================

func _on_inventory_changed() -> void:
	update_visual_state()


# ============================================================
# VISUAL STATE
# ============================================================

func update_visual_state() -> void:
	if not is_node_ready():
		return

	if not is_instance_valid(loaded_variant):
		return

	if not is_instance_valid(empty_variant):
		return

	var has_loaded_rocket: bool = (
		launcher_installed
		and Economy.rockets > 0
		and not is_reloading
	)

	loaded_variant.visible = has_loaded_rocket

	empty_variant.visible = (
		launcher_installed
		and not has_loaded_rocket
	)


# ============================================================
# PROCESS / RELOAD
# ============================================================

func _process(delta: float) -> void:
	if not launcher_installed:
		return

	# Reload continues even if the player switches weapons.
	if is_reloading:
		reload_timer = maxf(
			reload_timer - delta,
			0.0
		)

		if reload_timer <= 0.0:
			is_reloading = false
			update_visual_state()

	if not weapon_active:
		return

	if Input.is_action_just_pressed("fire"):
		try_launch()


# ============================================================
# PLAYER REFERENCE
# ============================================================

func get_player_ship() -> Node2D:
	var current: Node = get_parent()

	while current != null:
		if current is Node2D and current.is_in_group("player"):
			return current as Node2D

		current = current.get_parent()

	return null


# ============================================================
# ROCKET LAUNCH
# ============================================================

func try_launch() -> void:
	if not launcher_installed or not weapon_active:
		return

	if is_reloading:
		return

	if Economy.rockets <= 0:
		update_visual_state()
		return

	if rocket_scene == null:
		push_error(
			"ROCKET LAUNCHER: PlayerRocket.tscn is not assigned."
		)
		return

	var current_scene: Node = get_tree().current_scene

	if current_scene == null:
		push_error("ROCKET LAUNCHER: Current scene unavailable.")
		return

	var rocket: Area2D = rocket_scene.instantiate() as Area2D

	if rocket == null:
		push_error("ROCKET LAUNCHER: Rocket root must be Area2D.")
		return

	if not rocket.has_method("configure"):
		rocket.free()
		push_error("ROCKET LAUNCHER: Rocket configure() is missing.")
		return

	var ship: Node2D = get_player_ship()

	# Consume only when the projectile is ready to launch.
	if not Economy.consume_rocket():
		rocket.free()
		update_visual_state()
		return

	# Add the rocket to the actual game scene.
	current_scene.add_child(rocket)

	# Use the launch marker's exact world position and orientation.
	var launch_rotation: float = launch_point.global_rotation

	rocket.global_position = launch_point.global_position

	rocket.call(
		"configure",
		launch_rotation,
		rocket_speed,
		rocket_damage,
		ship
	)

	# Begin reload after a successful launch.
	is_reloading = true
	reload_timer = reload_duration

	update_visual_state()

	print("ROCKET LAUNCHED | REMAINING: ", Economy.rockets)
