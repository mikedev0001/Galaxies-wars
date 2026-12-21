
extends Node2D

# GALACTIC FRONTIER - MACHINE GUN

@export_group("Weapon")
@export var bullet_scene: PackedScene
@export var fire_rate: float = 0.15
@export var bullet_damage: float = 25.0
@export var bullet_speed: float = 1400.0

@export_group("Firing")
@export var automatic_fire: bool = true

@export_group("Muzzle Flash")
@export_range(4, 40) var particle_amount: int = 16
@export var particle_lifetime: float = 0.12
@export var particle_speed_min: float = 100.0
@export var particle_speed_max: float = 260.0

@onready var muzzle: Marker2D = $Muzzle
@onready var muzzle_flash: GPUParticles2D = $Muzzle/MuzzleFlash

var fire_timer: float = 0.0


func _ready() -> void:
    setup_muzzle_flash()


func _process(delta: float) -> void:
    fire_timer = maxf(fire_timer - delta, 0.0)

    var firing: bool

    if automatic_fire:
        firing = Input.is_action_pressed("fire")
    else:
        firing = Input.is_action_just_pressed("fire")

    if firing and fire_timer <= 0.0:
        fire_bullet()
        fire_timer = fire_rate


func setup_muzzle_flash() -> void:
    muzzle_flash.emitting = false
    muzzle_flash.one_shot = true
    muzzle_flash.explosiveness = 1.0
    muzzle_flash.amount = particle_amount
    muzzle_flash.lifetime = particle_lifetime
    muzzle_flash.local_coords = true

    var material: ParticleProcessMaterial = ParticleProcessMaterial.new()

    material.direction = Vector3(0.0, -1.0, 0.0)
    material.spread = 30.0

    material.initial_velocity_min = particle_speed_min
    material.initial_velocity_max = particle_speed_max

    material.gravity = Vector3.ZERO

    material.scale_min = 0.12
    material.scale_max = 0.35

    material.damping_min = 100.0
    material.damping_max = 180.0

    material.color = Color(1.0, 0.65, 0.2, 1.0)

    muzzle_flash.process_material = material
    muzzle_flash.texture = create_particle_texture()


func create_particle_texture() -> Texture2D:
    var image: Image = Image.create(
        32,
        32,
        false,
        Image.FORMAT_RGBA8
    )

    var center: Vector2 = Vector2(15.5, 15.5)

    for y: int in range(32):
        for x: int in range(32):
            var distance: float = Vector2(x, y).distance_to(center)
            var alpha: float = clampf(1.0 - distance / 16.0, 0.0, 1.0)
            alpha = pow(alpha, 1.8)

            image.set_pixel(
                x,
                y,
                Color(1.0, 1.0, 1.0, alpha)
            )

    return ImageTexture.create_from_image(image)


func fire_bullet() -> void:
    if bullet_scene == null:
        push_warning("MachineGun: No bullet scene assigned.")
        return

    # Trigger the muzzle particles.
    muzzle_flash.restart()

    var instance: Node = bullet_scene.instantiate()

    if not instance is Area2D:
        instance.queue_free()
        return

    var bullet: Area2D = instance as Area2D
    get_tree().current_scene.add_child(bullet)

    bullet.global_position = muzzle.global_position
    bullet.global_rotation = muzzle.global_rotation

    bullet.set(
        "direction",
        Vector2.UP.rotated(muzzle.global_rotation)
    )

    bullet.set("damage", bullet_damage)
    bullet.set("speed", bullet_speed)
