
extends CharacterBody2D

enum FighterState {
	PATROL,
	ENGAGE,
	ATTACK,
	REGROUP
}

var current_state: FighterState = FighterState.PATROL

@export_group("Health")
@export var max_health: float = 100.0

var current_health: float = 100.0
var is_destroyed: bool = false

@export_group("Movement")
@export var maximum_speed: float = 210.0
@export var acceleration: float = 120.0
@export var rotation_speed: float = 3.0

@export_group("Patrol")
@export var patrol_radius: float = 250.0
@export var patrol_speed: float = 0.25

@export_group("Combat")
@export var preferred_distance: float = 350.0
@export var distance_tolerance: float = 50.0
@export var firing_range: float = 500.0

@export_group("References")
@export var ship_sprite: Sprite2D
@export var weapon_system: Node

var patrol_center: Vector2
var patrol_angle: float = 0.0
var patrol_target: Vector2

var target: Node2D = null
var last_known_target_position: Vector2 = Vector2.ZERO
var has_target_position: bool = false


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	current_health = max_health

	if ship_sprite == null:
		ship_sprite = get_node_or_null("ShipSprite") as Sprite2D

	if weapon_system == null:
		weapon_system = get_node_or_null("WeaponSystem")

	patrol_center = global_position
	patrol_angle = randf_range(0.0, TAU)

	update_patrol_target()


func _physics_process(delta: float) -> void:
	if is_destroyed:
		return

	if is_instance_valid(target):
		last_known_target_position = target.global_position
		has_target_position = true
	elif target != null:
		target = null
		clear_target()

	match current_state:
		FighterState.PATROL:
			update_patrol(delta)
		FighterState.ENGAGE:
			update_combat(delta)
		FighterState.ATTACK:
			update_combat(delta)
		FighterState.REGROUP:
			update_regroup(delta)

	move_and_slide()


# ------------------------------------------------------------
# HEALTH AND DAMAGE
# ------------------------------------------------------------

func take_damage(amount: float) -> void:
	if is_destroyed or amount <= 0.0:
		return

	current_health = maxf(current_health - amount, 0.0)

	print(
		"FIGHTER HIT: ", name,
		" | HP: ", current_health, "/", max_health
	)

	if current_health <= 0.0:
		destroy_fighter()


func destroy_fighter() -> void:
	if is_destroyed:
		return

	is_destroyed = true
	current_health = 0.0

	print("FIGHTER DESTROYED: ", name)

	set_physics_process(false)
	set_process(false)

	queue_free()


# ------------------------------------------------------------
# PATROL
# ------------------------------------------------------------

func update_patrol(delta: float) -> void:
	patrol_angle += patrol_speed * delta
	update_patrol_target()

	move_toward_position(patrol_target, delta)

	if global_position.distance_to(patrol_target) < 30.0:
		patrol_angle += 0.3


func update_patrol_target() -> void:
	patrol_target = patrol_center + Vector2.RIGHT.rotated(patrol_angle) * patrol_radius


# ------------------------------------------------------------
# TARGET COMMUNICATION
# ------------------------------------------------------------

func receive_target(reported_target: Node2D) -> void:
	if not is_instance_valid(reported_target):
		return

	target = reported_target
	last_known_target_position = reported_target.global_position
	has_target_position = true
	current_state = FighterState.ENGAGE


func update_target_position(position: Vector2) -> void:
	last_known_target_position = position
	has_target_position = true


func clear_target() -> void:
	target = null
	has_target_position = false

	if current_state == FighterState.ENGAGE or current_state == FighterState.ATTACK:
		current_state = FighterState.REGROUP


# ------------------------------------------------------------
# COMBAT
# ------------------------------------------------------------

func update_combat(delta: float) -> void:
	if not has_target_position:
		current_state = FighterState.REGROUP
		return

	var distance: float = global_position.distance_to(last_known_target_position)
	var direction: Vector2 = global_position.direction_to(last_known_target_position)

	face_position(last_known_target_position, delta)

	if distance > firing_range:
		current_state = FighterState.ENGAGE
	else:
		current_state = FighterState.ATTACK

	var desired_direction: Vector2 = Vector2.ZERO

	if distance > preferred_distance + distance_tolerance:
		desired_direction = direction
	elif distance < preferred_distance - distance_tolerance:
		desired_direction = -direction

	move_in_direction(desired_direction, delta)


# ------------------------------------------------------------
# REGROUP
# ------------------------------------------------------------

func update_regroup(delta: float) -> void:
	move_toward_position(patrol_center, delta)

	if global_position.distance_to(patrol_center) < 40.0:
		current_state = FighterState.PATROL


# ------------------------------------------------------------
# MOVEMENT
# ------------------------------------------------------------

func move_toward_position(position: Vector2, delta: float) -> void:
	var direction: Vector2 = global_position.direction_to(position)
	var distance: float = global_position.distance_to(position)
	var desired_speed: float = minf(maximum_speed, distance * 2.0)

	velocity = velocity.move_toward(
		direction * desired_speed,
		acceleration * delta
	)

	if velocity.length_squared() > 1.0:
		face_direction(velocity.normalized(), delta)


func move_in_direction(direction: Vector2, delta: float) -> void:
	velocity = velocity.move_toward(
		direction * maximum_speed,
		acceleration * delta
	)


func face_position(position: Vector2, delta: float) -> void:
	var direction: Vector2 = global_position.direction_to(position)
	face_direction(direction, delta)


func face_direction(direction: Vector2, delta: float) -> void:
	if direction.length_squared() < 0.001:
		return

	var target_angle: float = direction.angle() + PI / 2.0
	rotation = rotate_toward(rotation, target_angle, rotation_speed * delta)
