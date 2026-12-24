
extends Node2D

# =========================================================
# GALACTIC FRONTIER - PLAYER MACHINE GUN
# + WEAPON SELECTION SUPPORT
# =========================================================


# =========================================================
# WEAPON CONFIGURATION
# =========================================================

@export_group("Weapon")

@export var bullet_scene: PackedScene = preload(
	"res://Scenes/Player/bullet.tscn"
)

@export var fire_rate: float = 0.15
@export var bullet_damage: float = 25.0
@export var bullet_speed: float = 1400.0

@export var automatic_fire: bool = true


# =========================================================
# NODE REFERENCES
# =========================================================

@onready var muzzle: Marker2D = $Muzzle
@onready var muzzle_flash: GPUParticles2D = $Muzzle/MuzzleFlash


# =========================================================
# VARIABLES
# =========================================================

var fire_timer: float = 0.0

# The machine gun starts enabled.
# PlayerShip controls this when switching weapons.
var weapon_active: bool = true


# =========================================================
# READY
# =========================================================

func _ready() -> void:
	if bullet_scene == null:
		push_error("MACHINE GUN: Bullet scene is missing.")
		set_process(false)
		return

	if not is_instance_valid(muzzle):
		push_error("MACHINE GUN: Muzzle not found.")
		set_process(false)
		return


# =========================================================
# WEAPON SELECTION
# =========================================================

func set_weapon_active(active: bool) -> void:
	weapon_active = active


func is_weapon_active() -> bool:
	return weapon_active


# =========================================================
# PROCESS
# =========================================================

func _process(delta: float) -> void:
	fire_timer = maxf(
		fire_timer - delta,
		0.0
	)

	# Do nothing while another weapon is selected.
	if not weapon_active:
		return

	if automatic_fire:
		if Input.is_action_pressed("fire"):
			try_fire()
	else:
		if Input.is_action_just_pressed("fire"):
			try_fire()


# =========================================================
# FIRE CONTROL
# =========================================================

func try_fire() -> void:
	if not weapon_active:
		return

	if fire_timer > 0.0:
		return

	if fire_bullet():
		fire_timer = fire_rate


# =========================================================
# BULLET CREATION
# =========================================================

func fire_bullet() -> bool:
	if bullet_scene == null:
		return false

	if not is_instance_valid(muzzle):
		return false

	var current_scene: Node = get_tree().current_scene

	if current_scene == null:
		push_error("MACHINE GUN: Current scene is unavailable.")
		return false

	# Create the bullet first.
	var bullet_instance: Node = bullet_scene.instantiate()

	if not bullet_instance is Area2D:
		if is_instance_valid(bullet_instance):
			bullet_instance.free()

		push_error("MACHINE GUN: Bullet root must be Area2D.")
		return false

	var bullet: Area2D = bullet_instance as Area2D

	# Consume ammunition only if the bullet can be created.
	if not Economy.consume_ammunition(1):
		bullet.free()
		return false

	# Add the projectile to the active game scene.
	current_scene.add_child(bullet)

	bullet.global_position = muzzle.global_position
	bullet.global_rotation = muzzle.global_rotation

	# Determine firing direction.
	var bullet_direction: Vector2 = Vector2.UP.rotated(
		muzzle.global_rotation
	)

	# Configure projectile.
	bullet.set("direction", bullet_direction)
	bullet.set("damage", bullet_damage)
	bullet.set("speed", bullet_speed)

	# Muzzle flash.
	if is_instance_valid(muzzle_flash):
		muzzle_flash.restart()
		muzzle_flash.emitting = true

	return true
