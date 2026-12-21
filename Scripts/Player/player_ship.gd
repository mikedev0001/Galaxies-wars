
extends CharacterBody2D

# GALACTIC FRONTIER - PLAYER SHIP

@export_group("Movement")
@export var forward_speed: float = 650.0
@export var reverse_speed: float = 150.0
@export var strafe_speed: float = 180.0

@export var forward_acceleration: float = 450.0
@export var boost_acceleration: float = 750.0
@export var reverse_acceleration: float = 180.0
@export var strafe_acceleration: float = 220.0
@export var friction: float = 100.0

@export_group("Boost")
@export var boost_multiplier: float = 2.0

@export_group("Rotation")
@export var mouse_deadzone: float = 25.0
@export var rotation_smoothing: float = 2.0

@export_group("Banking")
@export var max_bank_angle: float = 12.0
@export var banking_smoothing: float = 5.0

@onready var ship_sprite: Sprite2D = $ShipSprite
@onready var camera: Camera2D = $Camera2D

@onready var engine_left: GPUParticles2D = $EngineLeft
@onready var engine_right: GPUParticles2D = $EngineRight


func _ready() -> void:
	add_to_group("player")

	# FIXED PLAYER CAMERA
	camera.enabled = true
	camera.position = Vector2.ZERO
	camera.offset = Vector2.ZERO
	camera.position_smoothing_enabled = false
	camera.rotation_smoothing_enabled = false
	camera.drag_horizontal_enabled = false
	camera.drag_vertical_enabled = false
	camera.ignore_rotation = true
	camera.make_current()

	engine_left.emitting = false
	engine_right.emitting = false


func _physics_process(delta: float) -> void:
	rotate_towards_mouse(delta)
	handle_movement(delta)
	update_banking(delta)
	move_and_slide()


# -----------------------------
# SMOOTH ROTATION
# -----------------------------

func rotate_towards_mouse(delta: float) -> void:
	var direction := get_global_mouse_position() - global_position

	if direction.length_squared() < mouse_deadzone * mouse_deadzone:
		return

	var target_angle := direction.angle() + PI / 2.0
	var weight := 1.0 - exp(-rotation_smoothing * delta)

	rotation = lerp_angle(rotation, target_angle, weight)


# -----------------------------
# MOVEMENT
# -----------------------------

func handle_movement(delta: float) -> void:
	var forward := Vector2.UP.rotated(rotation)
	var right := Vector2.RIGHT.rotated(rotation)

	var forward_input := Input.get_axis(
		"move_backward",
		"move_forward"
	)

	var strafe_input := Input.get_axis(
		"move_left",
		"move_right"
	)

	var boosting := Input.is_action_pressed("boost") and forward_input > 0.0
	var target_velocity := Vector2.ZERO

	if forward_input > 0.0:
		var speed := forward_speed

		if boosting:
			speed *= boost_multiplier

		target_velocity += forward * speed

	elif forward_input < 0.0:
		target_velocity += forward * -reverse_speed

	target_velocity += right * strafe_input * strafe_speed

	var acceleration_rate := friction

	if forward_input > 0.0:
		acceleration_rate = forward_acceleration

		if boosting:
			acceleration_rate = boost_acceleration

	elif forward_input < 0.0:
		acceleration_rate = reverse_acceleration

	elif strafe_input != 0.0:
		acceleration_rate = strafe_acceleration

	velocity = velocity.move_toward(
		target_velocity,
		acceleration_rate * delta
	)

	update_engines(forward_input > 0.0)


# -----------------------------
# VISUAL BANKING
# -----------------------------

func update_banking(delta: float) -> void:
	var strafe_input := Input.get_axis(
		"move_left",
		"move_right"
	)

	var target_bank := -strafe_input * deg_to_rad(max_bank_angle)
	var weight := 1.0 - exp(-banking_smoothing * delta)

	ship_sprite.rotation = lerp_angle(
		ship_sprite.rotation,
		target_bank,
		weight
	)


# -----------------------------
# ENGINE EFFECTS
# -----------------------------

func update_engines(forward_thrust: bool) -> void:
	engine_left.emitting = forward_thrust
	engine_right.emitting = forward_thrust
