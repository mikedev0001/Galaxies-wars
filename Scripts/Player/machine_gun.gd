
extends Node2D

# GALACTIC FRONTIER - PLAYER MACHINE GUN


@export_group("Weapon")
@export var bullet_scene: PackedScene = preload("res://Scenes/Player/bullet.tscn")
@export var fire_rate: float = 0.15
@export var bullet_damage: float = 25.0
@export var bullet_speed: float = 1400.0
@export var automatic_fire: bool = true


@onready var muzzle: Marker2D = $Muzzle
@onready var muzzle_flash: GPUParticles2D = $Muzzle/MuzzleFlash


var fire_timer: float = 0.0


func _ready() -> void:

	if bullet_scene == null:
		push_error("MACHINE GUN: Bullet scene is missing.")
		return

	if muzzle == null:
		push_error("MACHINE GUN: Muzzle not found.")
		return


func _process(delta: float) -> void:

	fire_timer = maxf(fire_timer - delta, 0.0)

	if automatic_fire:

		if Input.is_action_pressed("fire"):
			try_fire()

	else:

		if Input.is_action_just_pressed("fire"):
			try_fire()


# ==========================================
# FIRE CONTROL
# ==========================================

func try_fire() -> void:

	if fire_timer > 0.0:
		return

	fire_bullet()

	fire_timer = fire_rate


# ==========================================
# CREATE BULLET
# ==========================================

func fire_bullet() -> void:

	if bullet_scene == null:
		return

	var bullet: Area2D = bullet_scene.instantiate() as Area2D

	if bullet == null:
		return

	get_tree().current_scene.add_child(bullet)

	bullet.global_position = muzzle.global_position
	bullet.global_rotation = muzzle.global_rotation

	var bullet_direction: Vector2 = Vector2.UP.rotated(
		muzzle.global_rotation
	)

	bullet.set("direction", bullet_direction)
	bullet.set("damage", bullet_damage)
	bullet.set("speed", bullet_speed)

	# Restart muzzle flash.

	if is_instance_valid(muzzle_flash):
		muzzle_flash.emitting = false
		muzzle_flash.restart()
		muzzle_flash.emitting = true
