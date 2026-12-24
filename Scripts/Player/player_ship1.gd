
extends CharacterBody2D

# GALACTIC FRONTIER - HEAVY SPACECRAFT FLIGHT CONTROLLER
# + HULL INTEGRITY
# + IMPACT INTEGRITY
# + PHYSICAL ASTEROID COLLISIONS
# + GALAXY MAP
# + WEAPON SELECTION
# + DYNAMIC ROCKET LAUNCHER


signal health_changed(current_health: float, maximum_health: float)
signal impact_integrity_changed(current_integrity: float, maximum_integrity: float)
signal ship_destroyed
signal weapon_changed(weapon_type: int)


# =========================================================
# HULL INTEGRITY
# =========================================================

@export_group("Hull Integrity")

@export var maximum_health: float = 100.0
@export var starting_health: float = 100.0


# =========================================================
# IMPACT INTEGRITY
# =========================================================

@export_group("Impact Integrity")

@export var maximum_impact_integrity: float = 100.0
@export var starting_impact_integrity: float = 100.0

@export_subgroup("Collision Damage")

@export var minimum_impact_speed: float = 0.0
@export var impact_damage_multiplier: float = 0.12
@export var impact_cooldown: float = 0.65


# =========================================================
# COLLISION PHYSICS
# =========================================================

@export_group("Collision Physics")

@export var asteroid_push_multiplier: float = 0.8
@export var collision_deceleration: float = 220.0
@export var maximum_collision_brake_duration: float = 4.0


# =========================================================
# THROTTLE
# =========================================================

@export_group("Throttle")

@export var maximum_throttle: float = 100.0
@export var throttle_change_speed: float = 18.0


# =========================================================
# ENGINE PHYSICS
# =========================================================

@export_group("Engine Physics")

@export var maximum_thrust: float = 300.0
@export var mass: float = 3.0
@export var linear_drag: float = 0.18


# =========================================================
# BRAKING
# =========================================================

@export_group("Braking")

@export var brake_deceleration: float = 140.0


# =========================================================
# ROTATION PHYSICS
# =========================================================

@export_group("Rotation Physics")

@export var rotation_acceleration: float = 0.9
@export var maximum_rotation_speed: float = 0.75
@export var rotation_damping: float = 1.1


# =========================================================
# ENGINE VISUALS
# =========================================================

@export_group("Engine Visuals")

@export var minimum_engine_amount: float = 0.0
@export var maximum_engine_amount: float = 1.0


# =========================================================
# UPGRADES
# =========================================================

@export_group("Upgrades")

@export var side_engine_thrust_multiplier: float = 1.25


# =========================================================
# WEAPON SCENES
# =========================================================

@export_group("Weapon Scenes")

@export var rocket_launcher_scene: PackedScene


# =========================================================
# GALAXY MAP
# =========================================================

const GALAXY_MAP_SCENE: PackedScene = preload(
	"res://Scenes/GUI/GalaxyMap.tscn"
)

var galaxy_map_instance: CanvasLayer = null
var galaxy_map_open: bool = false


# =========================================================
# WEAPON SYSTEM
# =========================================================

enum WeaponType {
	MACHINE_GUN,
	ROCKET
}

var active_weapon: int = WeaponType.MACHINE_GUN


# =========================================================
# NODE REFERENCES
# =========================================================

@onready var engine_left: Node2D = $EngineMounts/EngineLeft
@onready var engine_center: Node2D = $EngineMounts/EngineCenter
@onready var engine_right: Node2D = $EngineMounts/EngineRight

@onready var left_particles: GPUParticles2D = $EngineMounts/EngineLeft/EngineParticles
@onready var center_particles: GPUParticles2D = $EngineMounts/EngineCenter/EngineParticles
@onready var right_particles: GPUParticles2D = $EngineMounts/EngineRight/EngineParticles

@onready var camera: Camera2D = $Camera2D

@onready var machine_gun: Node2D = $WeaponMount/MachineGun

# Reserved exclusively for the future laser.
@onready var missile_mount_left: Node2D = $MissileMountLeft

# Rockets only.
@onready var missile_mount_right: Node2D = $MissileMountRight

var rocket_launcher: Node2D = null


# =========================================================
# FLIGHT VARIABLES
# =========================================================

var throttle: float = 0.0
var angular_velocity: float = 0.0
var ship_velocity: Vector2 = Vector2.ZERO

var side_engines_installed: bool = false


# =========================================================
# HEALTH VARIABLES
# =========================================================

var current_health: float = 100.0
var is_destroyed: bool = false


# =========================================================
# IMPACT VARIABLES
# =========================================================

var current_impact_integrity: float = 100.0
var impact_timer: float = 0.0

var collision_brake_timer: float = 0.0


# =========================================================
# READY
# =========================================================

func _ready() -> void:

	add_to_group("player")

	# Correct movement mode for a top-down spacecraft.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	current_health = clampf(
		starting_health,
		0.0,
		maximum_health
	)

	current_impact_integrity = clampf(
		starting_impact_integrity,
		0.0,
		maximum_impact_integrity
	)

	ship_velocity = velocity

	# Camera setup.
	camera.enabled = true
	camera.position = Vector2.ZERO
	camera.offset = Vector2.ZERO

	camera.position_smoothing_enabled = false
	camera.rotation_smoothing_enabled = false

	camera.drag_horizontal_enabled = false
	camera.drag_vertical_enabled = false

	camera.ignore_rotation = true
	camera.make_current()

	# Economy connection.
	if not Economy.inventory_changed.is_connected(update_ship_upgrades):
		Economy.inventory_changed.connect(update_ship_upgrades)

	update_ship_upgrades()

	active_weapon = WeaponType.MACHINE_GUN
	update_weapon_selection()

	health_changed.emit(
		current_health,
		maximum_health
	)

	impact_integrity_changed.emit(
		current_impact_integrity,
		maximum_impact_integrity
	)

	if current_health <= 0.0:
		destroy_ship()


# =========================================================
# PHYSICS PROCESS
# =========================================================

func _physics_process(delta: float) -> void:

	if is_destroyed:
		return

	if impact_timer > 0.0:
		impact_timer = maxf(impact_timer - delta, 0.0)

	update_throttle(delta)
	update_rotation(delta)
	update_engine_physics(delta)

	# Collision braking is applied after engine acceleration.
	update_collision_braking(delta)

	update_engine_visuals()

	velocity = ship_velocity

	var incoming_velocity: Vector2 = velocity

	move_and_slide()

	ship_velocity = velocity

	handle_asteroid_collisions(
		incoming_velocity,
		delta
	)

	# Keep the CharacterBody velocity synchronized.
	velocity = ship_velocity


# =========================================================
# COLLISION BRAKING
# =========================================================

func update_collision_braking(delta: float) -> void:

	if collision_brake_timer <= 0.0:
		return

	ship_velocity = ship_velocity.move_toward(
		Vector2.ZERO,
		collision_deceleration * delta
	)

	collision_brake_timer = maxf(
		collision_brake_timer - delta,
		0.0
	)

	if ship_velocity.length() < 3.0:

		ship_velocity = Vector2.ZERO
		collision_brake_timer = 0.0


# =========================================================
# ASTEROID COLLISIONS
# =========================================================

func handle_asteroid_collisions(
	incoming_velocity: Vector2,
	delta: float
) -> void:

	var processed_asteroids: Dictionary = {}

	for i: int in range(get_slide_collision_count()):

		var collision: KinematicCollision2D = get_slide_collision(i)

		var collider: Object = collision.get_collider()

		if not collider is RigidBody2D:
			continue

		var asteroid: RigidBody2D = collider as RigidBody2D

		if not asteroid.is_in_group("asteroids"):
			continue

		var asteroid_id: int = asteroid.get_instance_id()

		# Prevent processing the same asteroid twice in one frame.
		if processed_asteroids.has(asteroid_id):
			continue

		processed_asteroids[asteroid_id] = true

		var collision_normal: Vector2 = collision.get_normal()

		# Positive impact speed means movement into the asteroid.
		var impact_speed: float = maxf(
			0.0,
			-incoming_velocity.dot(collision_normal)
		)

		if impact_speed <= 0.1:
			continue

		process_asteroid_impact(
			asteroid,
			collision_normal,
			impact_speed
		)

		# Start braking the spacecraft.
		var required_brake_time: float = (
			incoming_velocity.length()
			/ maxf(collision_deceleration, 0.01)
		) + 0.5

		collision_brake_timer = maxf(
			collision_brake_timer,
			minf(
				required_brake_time,
				maximum_collision_brake_duration
			)
		)


func process_asteroid_impact(
	asteroid: RigidBody2D,
	collision_normal: Vector2,
	impact_speed: float
) -> void:

	if not is_instance_valid(asteroid):
		return

	# -----------------------------------------------------
	# PUSH ASTEROID AWAY FROM SHIP
	# -----------------------------------------------------

	var impulse_strength: float = (
		maxf(mass, 0.01)
		* impact_speed
		* asteroid_push_multiplier
	)

	var asteroid_impulse: Vector2 = (
		-collision_normal * impulse_strength
	)

	asteroid.apply_central_impulse(asteroid_impulse)

	# -----------------------------------------------------
	# IMPACT INTEGRITY DAMAGE
	# -----------------------------------------------------

	if impact_speed <= minimum_impact_speed:
		return

	if impact_timer > 0.0:
		return

	impact_timer = impact_cooldown

	var impact_damage: float = (
		impact_speed * impact_damage_multiplier
	)

	damage_impact_integrity(impact_damage)

	print(
		"ASTEROID IMPACT | Speed: ",
		roundf(impact_speed),
		" | Damage: ",
		roundf(impact_damage),
		" | Asteroid pushed"
	)


# =========================================================
# HULL INTEGRITY SYSTEM
# =========================================================

func take_damage(amount: float) -> void:

	if is_destroyed or amount <= 0.0:
		return

	current_health = maxf(
		current_health - amount,
		0.0
	)

	health_changed.emit(
		current_health,
		maximum_health
	)

	print(
		"SHIP DAMAGED: ",
		current_health,
		" / ",
		maximum_health
	)

	if current_health <= 0.0:
		destroy_ship()


func repair_ship(amount: float) -> float:

	if is_destroyed or amount <= 0.0:
		return 0.0

	var previous_health: float = current_health

	current_health = minf(
		current_health + amount,
		maximum_health
	)

	var restored_health: float = current_health - previous_health

	if restored_health > 0.0:

		health_changed.emit(
			current_health,
			maximum_health
		)

		print(
			"SHIP REPAIRED: ",
			current_health,
			" / ",
			maximum_health
		)

	return restored_health


func get_health_percentage() -> float:

	if maximum_health <= 0.0:
		return 0.0

	return (current_health / maximum_health) * 100.0


func destroy_ship() -> void:

	if is_destroyed:
		return

	is_destroyed = true

	current_health = 0.0
	throttle = 0.0
	angular_velocity = 0.0

	ship_velocity = Vector2.ZERO
	velocity = Vector2.ZERO

	center_particles.emitting = false
	left_particles.emitting = false
	right_particles.emitting = false

	set_weapons_enabled(false)

	health_changed.emit(
		current_health,
		maximum_health
	)

	ship_destroyed.emit()

	print("WARNING: SHIP HULL DESTROYED")


# =========================================================
# IMPACT INTEGRITY SYSTEM
# =========================================================

func damage_impact_integrity(amount: float) -> void:

	if is_destroyed or amount <= 0.0:
		return

	var overflow_damage: float = maxf(
		amount - current_impact_integrity,
		0.0
	)

	current_impact_integrity = maxf(
		current_impact_integrity - amount,
		0.0
	)

	impact_integrity_changed.emit(
		current_impact_integrity,
		maximum_impact_integrity
	)

	print(
		"IMPACT INTEGRITY: ",
		roundf(current_impact_integrity),
		" / ",
		maximum_impact_integrity
	)

	# Transfer excess damage to the hull.
	if overflow_damage > 0.0:
		take_damage(overflow_damage * 0.5)


func repair_impact_integrity(amount: float) -> float:

	if is_destroyed or amount <= 0.0:
		return 0.0

	var previous_integrity: float = current_impact_integrity

	current_impact_integrity = minf(
		current_impact_integrity + amount,
		maximum_impact_integrity
	)

	var restored: float = (
		current_impact_integrity - previous_integrity
	)

	if restored > 0.0:

		impact_integrity_changed.emit(
			current_impact_integrity,
			maximum_impact_integrity
		)

	return restored


func get_impact_integrity_percentage() -> float:

	if maximum_impact_integrity <= 0.0:
		return 0.0

	return (
		current_impact_integrity
		/ maximum_impact_integrity
	) * 100.0


# =========================================================
# FLIGHT CONTROLLER
# =========================================================

func update_throttle(delta: float) -> void:

	var throttle_input: float = 0.0

	if Input.is_action_pressed("throttle_up"):
		throttle_input += 1.0

	if Input.is_action_pressed("throttle_down"):
		throttle_input -= 1.0

	throttle += throttle_input * throttle_change_speed * delta

	throttle = clampf(
		throttle,
		0.0,
		maximum_throttle
	)


func update_rotation(delta: float) -> void:

	var rotation_input: float = 0.0

	if Input.is_action_pressed("turn_left"):
		rotation_input -= 1.0

	if Input.is_action_pressed("turn_right"):
		rotation_input += 1.0

	angular_velocity += rotation_input * rotation_acceleration * delta

	angular_velocity = clampf(
		angular_velocity,
		-maximum_rotation_speed,
		maximum_rotation_speed
	)

	if rotation_input == 0.0:

		angular_velocity = move_toward(
			angular_velocity,
			0.0,
			rotation_damping * delta
		)

	rotation += angular_velocity * delta


func update_engine_physics(delta: float) -> void:

	var forward_direction: Vector2 = Vector2.UP.rotated(rotation)

	var thrust_percentage: float = (
		throttle / maxf(maximum_throttle, 0.01)
	)

	var engine_multiplier: float = 1.0

	if side_engines_installed:
		engine_multiplier = side_engine_thrust_multiplier

	var acceleration: Vector2 = (
		forward_direction
		* maximum_thrust
		* engine_multiplier
		* thrust_percentage
		/ maxf(mass, 0.01)
	)

	ship_velocity += acceleration * delta

	if is_zero_approx(throttle) and Input.is_action_pressed("brake"):

		ship_velocity = ship_velocity.move_toward(
			Vector2.ZERO,
			brake_deceleration * delta
		)

	else:

		ship_velocity *= exp(-linear_drag * delta)


# =========================================================
# SHIP UPGRADES
# =========================================================

func update_ship_upgrades() -> void:

	side_engines_installed = Economy.has_upgrade("side_engines")

	engine_center.visible = true
	engine_left.visible = side_engines_installed
	engine_right.visible = side_engines_installed

	var rocket_installed: bool = Economy.has_rocket_launcher()

	if rocket_installed:
		install_rocket_launcher()
	else:
		uninstall_rocket_launcher()

	update_weapon_selection()
	update_engine_visuals()


# =========================================================
# INSTALL ROCKET LAUNCHER
# =========================================================

func install_rocket_launcher() -> void:

	if is_instance_valid(rocket_launcher):

		rocket_launcher.call(
			"set_launcher_installed",
			true
		)

		return

	var existing_launcher: Node = missile_mount_right.get_node_or_null(
		"RocketLauncher"
	)

	if existing_launcher is Node2D:

		rocket_launcher = existing_launcher as Node2D

	else:

		if rocket_launcher_scene == null:

			push_error(
				"ROCKET LAUNCHER: Assign RocketLauncher.tscn in PlayerShip Inspector."
			)

			return

		var launcher_instance: Node = rocket_launcher_scene.instantiate()

		if not launcher_instance is Node2D:

			launcher_instance.free()

			push_error(
				"ROCKET LAUNCHER: Scene root must be Node2D."
			)

			return

		rocket_launcher = launcher_instance as Node2D

		rocket_launcher.name = "RocketLauncher"
		rocket_launcher.position = Vector2.ZERO

		missile_mount_right.add_child(rocket_launcher)

	if not rocket_launcher.has_method("set_launcher_installed"):

		push_error(
			"ROCKET LAUNCHER: set_launcher_installed() is missing."
		)

		return

	rocket_launcher.call(
		"set_launcher_installed",
		true
	)

	print("ROCKET LAUNCHER INSTALLED")


# =========================================================
# UNINSTALL ROCKET LAUNCHER
# =========================================================

func uninstall_rocket_launcher() -> void:

	if not is_instance_valid(rocket_launcher):
		return

	if rocket_launcher.has_method("set_weapon_active"):

		rocket_launcher.call(
			"set_weapon_active",
			false
		)

	if rocket_launcher.has_method("set_launcher_installed"):

		rocket_launcher.call(
			"set_launcher_installed",
			false
		)

	if active_weapon == WeaponType.ROCKET:
		active_weapon = WeaponType.MACHINE_GUN


# =========================================================
# WEAPON SELECTION
# =========================================================

func cycle_weapon() -> void:

	if is_destroyed:
		return

	if not Economy.has_rocket_launcher():

		active_weapon = WeaponType.MACHINE_GUN
		update_weapon_selection()

		return

	if not is_instance_valid(rocket_launcher):

		push_warning(
			"ROCKET LAUNCHER: Not installed on the ship."
		)

		return

	match active_weapon:

		WeaponType.MACHINE_GUN:
			active_weapon = WeaponType.ROCKET

		WeaponType.ROCKET:
			active_weapon = WeaponType.MACHINE_GUN

	update_weapon_selection()

	match active_weapon:

		WeaponType.MACHINE_GUN:
			print("ACTIVE WEAPON: MACHINE GUN")

		WeaponType.ROCKET:
			print("ACTIVE WEAPON: ROCKET LAUNCHER")


func update_weapon_selection() -> void:

	if is_instance_valid(machine_gun):

		if machine_gun.has_method("set_weapon_active"):

			machine_gun.call(
				"set_weapon_active",
				active_weapon == WeaponType.MACHINE_GUN and not is_destroyed
			)

	if is_instance_valid(rocket_launcher):

		if rocket_launcher.has_method("set_weapon_active"):

			rocket_launcher.call(
				"set_weapon_active",
				active_weapon == WeaponType.ROCKET and not is_destroyed
			)

	weapon_changed.emit(active_weapon)


func set_weapons_enabled(enabled: bool) -> void:

	if is_instance_valid(machine_gun):

		if machine_gun.has_method("set_weapon_active"):

			machine_gun.call(
				"set_weapon_active",
				enabled and active_weapon == WeaponType.MACHINE_GUN
			)

	if is_instance_valid(rocket_launcher):

		if rocket_launcher.has_method("set_weapon_active"):

			rocket_launcher.call(
				"set_weapon_active",
				enabled and active_weapon == WeaponType.ROCKET
			)


func get_active_weapon_name() -> String:

	match active_weapon:

		WeaponType.MACHINE_GUN:
			return "MACHINE GUN"

		WeaponType.ROCKET:
			return "ROCKET LAUNCHER"

	return "UNKNOWN"


# =========================================================
# INPUT
# =========================================================

func _unhandled_input(event: InputEvent) -> void:

	# WEAPON SWITCHING - C

	if event is InputEventKey:

		var key_event: InputEventKey = event as InputEventKey

		if key_event.pressed and not key_event.echo:

			if key_event.keycode == KEY_C:

				if not galaxy_map_open:
					cycle_weapon()

				get_viewport().set_input_as_handled()

				return

	# GALAXY MAP - M

	if not event.is_action_pressed("open_galaxy_map"):
		return

	if event.is_echo():
		return

	if galaxy_map_instance == null:

		galaxy_map_instance = GALAXY_MAP_SCENE.instantiate() as CanvasLayer

		if galaxy_map_instance == null:

			push_error(
				"GalaxyMap scene root must be CanvasLayer."
			)

			return

		get_tree().root.add_child(galaxy_map_instance)

	if galaxy_map_open:

		galaxy_map_instance.close_map()
		galaxy_map_open = false

	else:

		galaxy_map_instance.open_map()
		galaxy_map_open = true

	get_viewport().set_input_as_handled()


# =========================================================
# ENGINE VISUALS
# =========================================================

func update_engine_visuals() -> void:

	var thrust_percentage: float = (
		throttle / maxf(maximum_throttle, 0.01)
	)

	var particle_amount: float = lerpf(
		minimum_engine_amount,
		maximum_engine_amount,
		thrust_percentage
	)

	center_particles.amount_ratio = particle_amount
	center_particles.emitting = throttle > 0.5

	left_particles.amount_ratio = particle_amount
	right_particles.amount_ratio = particle_amount

	left_particles.emitting = side_engines_installed and throttle > 0.5
	right_particles.emitting = side_engines_installed and throttle > 0.5
