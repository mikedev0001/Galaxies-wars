
extends CharacterBody2D

# GALACTIC FRONTIER - MODULAR FLIGHT CONTROLLER

@export_group("Throttle")
@export var maximum_throttle: float = 100.0
@export var throttle_change_speed: float = 25.0

@export_group("Engine Physics")
@export var maximum_thrust: float = 650.0
@export var mass: float = 1.0
@export var linear_drag: float = 0.025

@export_group("Braking")
@export var brake_deceleration: float = 220.0

@export_group("Rotation Physics")
@export var rotation_acceleration: float = 2.5
@export var maximum_rotation_speed: float = 1.8
@export var rotation_damping: float = 2.0

@export_group("Engine Visuals")
@export var minimum_engine_amount: float = 0.0
@export var maximum_engine_amount: float = 1.0

@export_group("Upgrades")
@export var side_engine_thrust_multiplier: float = 1.5


# ENGINE REFERENCES

@onready var engine_left: Node2D = $EngineMounts/EngineLeft
@onready var engine_center: Node2D = $EngineMounts/EngineCenter
@onready var engine_right: Node2D = $EngineMounts/EngineRight

@onready var left_particles: GPUParticles2D = $EngineMounts/EngineLeft/EngineParticles
@onready var center_particles: GPUParticles2D = $EngineMounts/EngineCenter/EngineParticles
@onready var right_particles: GPUParticles2D = $EngineMounts/EngineRight/EngineParticles

@onready var camera: Camera2D = $Camera2D


# FLIGHT VARIABLES

var throttle: float = 0.0
var angular_velocity: float = 0.0
var ship_velocity: Vector2 = Vector2.ZERO

var side_engines_installed: bool = false


func _ready() -> void:
	add_to_group("player")

	ship_velocity = velocity

	# Camera configuration
	camera.enabled = true
	camera.position = Vector2.ZERO
	camera.offset = Vector2.ZERO
	camera.position_smoothing_enabled = false
	camera.rotation_smoothing_enabled = false
	camera.drag_horizontal_enabled = false
	camera.drag_vertical_enabled = false
	camera.ignore_rotation = true
	camera.make_current()

	# Listen for purchased upgrades
	Economy.inventory_changed.connect(update_ship_upgrades)

	# Apply existing upgrades
	update_ship_upgrades()


func _physics_process(delta: float) -> void:
	update_throttle(delta)
	update_rotation(delta)
	update_engine_physics(delta)
	update_engine_visuals()

	velocity = ship_velocity
	move_and_slide()
	ship_velocity = velocity


# -----------------------------------------
# THROTTLE
# -----------------------------------------

func update_throttle(delta: float) -> void:
	var throttle_input: float = 0.0

	if Input.is_action_pressed("throttle_up"):
		throttle_input += 1.0

	if Input.is_action_pressed("throttle_down"):
		throttle_input -= 1.0

	throttle += throttle_input * throttle_change_speed * delta
	throttle = clampf(throttle, 0.0, maximum_throttle)


# -----------------------------------------
# ROTATION
# -----------------------------------------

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


# -----------------------------------------
# ENGINE PHYSICS
# -----------------------------------------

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

	# Brakes only work when throttle is zero.
	if is_zero_approx(throttle) and Input.is_action_pressed("brake"):
		ship_velocity = ship_velocity.move_toward(
			Vector2.ZERO,
			brake_deceleration * delta
		)
	else:
		ship_velocity *= exp(-linear_drag * delta)


# -----------------------------------------
# ENGINE UPGRADE SYSTEM
# -----------------------------------------

func update_ship_upgrades() -> void:
	side_engines_installed = Economy.has_upgrade("side_engines")

	# Center engine is always installed.
	engine_center.visible = true

	# Side engines only appear after purchase.
	engine_left.visible = side_engines_installed
	engine_right.visible = side_engines_installed

	update_engine_visuals()


# -----------------------------------------
# ENGINE VISUAL EFFECTS
# -----------------------------------------

func update_engine_visuals() -> void:
	var thrust_percentage: float = (
		throttle / maxf(maximum_throttle, 0.01)
	)

	var particle_amount: float = lerpf(
		minimum_engine_amount,
		maximum_engine_amount,
		thrust_percentage
	)

	# Center engine always works.
	center_particles.amount_ratio = particle_amount
	center_particles.emitting = throttle > 0.5

	# Side engines only work after purchase.
	left_particles.amount_ratio = particle_amount
	right_particles.amount_ratio = particle_amount

	left_particles.emitting = side_engines_installed and throttle > 0.5
	right_particles.emitting = side_engines_installed and throttle > 0.5
