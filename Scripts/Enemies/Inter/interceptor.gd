
extends CharacterBody2D

# ==================================================
# CRIMSON INTERCEPTOR
# RECONNAISSANCE / ESCORT AI
# ==================================================

signal target_detected(target: Node2D)
signal target_lost

enum ReconState {
	ESCORT,
	OBSERVING
}

var recon_state: ReconState = ReconState.ESCORT


# ==================================================
# HEALTH AND ARMOR
# ==================================================

@export_group("Durability")
@export var max_health: float = 100.0
@export var max_armor: float = 150.0

var current_health: float = 100.0
var current_armor: float = 150.0
var is_destroyed: bool = false


# ==================================================
# FIGHTER CONNECTION
# ==================================================

@export_group("Fighter Connection")
@export var fighter_path: NodePath


# ==================================================
# FORMATION
# ==================================================

@export_group("Escort Formation")
@export var formation_offset: Vector2 = Vector2(0.0, 220.0)
@export var formation_acceleration: float = 180.0
@export var formation_gain: float = 2.5
@export var maximum_correction_speed: float = 180.0
@export var rotation_speed: float = 3.5


# ==================================================
# RECONNAISSANCE
# ==================================================

@export_group("Reconnaissance")
@export var detection_range: float = 900.0
@export var report_interval: float = 0.15
@export var target_lost_grace: float = 5.0


# ==================================================
# OBSERVATION
# ==================================================

@export_group("Observation")
@export var face_target_during_combat: bool = true


# ==================================================
# INTERNAL DATA
# ==================================================

var fighter: Node2D = null
var tracked_target: Node2D = null

var last_known_target_position: Vector2 = Vector2.ZERO

var report_timer: float = 0.0
var target_lost_timer: float = 0.0

var target_is_detected: bool = false


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	current_health = max_health
	current_armor = max_armor

	find_fighter()


func _physics_process(delta: float) -> void:
	if is_destroyed:
		return

	if not is_instance_valid(fighter):
		find_fighter()

	if not is_instance_valid(fighter):
		velocity = velocity.move_toward(
			Vector2.ZERO,
			formation_acceleration * delta
		)

		move_and_slide()
		return

	update_reconnaissance(delta)
	update_formation(delta)
	update_rotation(delta)

	move_and_slide()


# ==================================================
# DAMAGE AND DESTRUCTION
# ==================================================

func take_damage(amount: float) -> void:
	if is_destroyed or amount <= 0.0:
		return

	var remaining_damage: float = amount

	# Armor absorbs incoming damage first.
	if current_armor > 0.0:
		var absorbed_damage: float = minf(
			current_armor,
			remaining_damage
		)

		current_armor -= absorbed_damage
		remaining_damage -= absorbed_damage

	# Remaining damage affects health.
	if remaining_damage > 0.0:
		current_health = maxf(
			current_health - remaining_damage,
			0.0
		)

	print(
		"INTERCEPTOR HIT: ", name,
		" | Armor: ", current_armor, "/", max_armor,
		" | Health: ", current_health, "/", max_health
	)

	if current_health <= 0.0:
		destroy_interceptor()


func destroy_interceptor() -> void:
	if is_destroyed:
		return

	is_destroyed = true

	current_health = 0.0
	current_armor = 0.0

	print("INTERCEPTOR DESTROYED: ", name)

	set_physics_process(false)
	set_process(false)

	queue_free()


# ==================================================
# FIGHTER CONNECTION
# ==================================================

func find_fighter() -> void:
	if not fighter_path.is_empty():
		fighter = get_node_or_null(fighter_path) as Node2D

	if not is_instance_valid(fighter):
		var fighters: Array[Node] = get_tree().get_nodes_in_group(
			"crimson_fighter"
		)

		for node in fighters:
			var possible_fighter: Node2D = node as Node2D

			if is_instance_valid(possible_fighter):
				fighter = possible_fighter
				break

	if is_instance_valid(fighter):
		print("INTERCEPTOR: Fighter connection established.")


# ==================================================
# RECONNAISSANCE SYSTEM
# ==================================================

func update_reconnaissance(delta: float) -> void:
	var detected_player: Node2D = find_player_in_range()

	if is_instance_valid(detected_player):
		target_lost_timer = 0.0
		target_is_detected = true

		if tracked_target != detected_player:
			tracked_target = detected_player
			last_known_target_position = tracked_target.global_position
			transmit_new_target()

		report_timer += delta

		if report_timer >= report_interval:
			report_timer = 0.0
			transmit_target_update()

	else:
		target_is_detected = false

		if is_instance_valid(tracked_target):
			target_lost_timer += delta

			if target_lost_timer >= target_lost_grace:
				terminate_tracking()

		elif tracked_target != null:
			target_lost_timer += delta

			if target_lost_timer >= target_lost_grace:
				terminate_tracking()


func find_player_in_range() -> Node2D:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")

	var closest_player: Node2D = null
	var closest_distance_squared: float = detection_range * detection_range

	for node in players:
		var possible_target: Node2D = node as Node2D

		if not is_instance_valid(possible_target):
			continue

		var distance_squared: float = global_position.distance_squared_to(
			possible_target.global_position
		)

		if distance_squared <= closest_distance_squared:
			closest_distance_squared = distance_squared
			closest_player = possible_target

	return closest_player


# ==================================================
# TARGET TRANSMISSION
# ==================================================

func transmit_new_target() -> void:
	if not is_instance_valid(fighter):
		return

	if not is_instance_valid(tracked_target):
		return

	if fighter.has_method("receive_target"):
		fighter.call("receive_target", tracked_target)

	target_detected.emit(tracked_target)

	recon_state = ReconState.OBSERVING

	print("INTERCEPTOR: HOSTILE TARGET DETECTED.")
	print("INTERCEPTOR: TARGET INFORMATION TRANSMITTED.")


func transmit_target_update() -> void:
	if not is_instance_valid(fighter):
		return

	if not is_instance_valid(tracked_target):
		return

	last_known_target_position = tracked_target.global_position

	if fighter.has_method("update_target_position"):
		fighter.call(
			"update_target_position",
			last_known_target_position
		)


func terminate_tracking() -> void:
	if is_instance_valid(fighter):
		if fighter.has_method("clear_target"):
			fighter.call("clear_target")

	tracked_target = null
	last_known_target_position = Vector2.ZERO

	target_lost_timer = 0.0
	report_timer = 0.0

	recon_state = ReconState.ESCORT

	target_lost.emit()

	print("INTERCEPTOR: TARGET LOST.")
	print("INTERCEPTOR: TRACKING TERMINATED.")


# ==================================================
# FORMATION FLIGHT
# ==================================================

func update_formation(delta: float) -> void:
	if not is_instance_valid(fighter):
		return

	var desired_position: Vector2 = fighter.to_global(
		formation_offset
	)

	var fighter_velocity: Vector2 = Vector2.ZERO

	if fighter is CharacterBody2D:
		var fighter_body: CharacterBody2D = fighter as CharacterBody2D
		fighter_velocity = fighter_body.velocity

	var position_error: Vector2 = desired_position - global_position

	var correction_velocity: Vector2 = position_error * formation_gain

	correction_velocity = correction_velocity.limit_length(
		maximum_correction_speed
	)

	var desired_velocity: Vector2 = (
		fighter_velocity + correction_velocity
	)

	velocity = velocity.move_toward(
		desired_velocity,
		formation_acceleration * delta
	)


# ==================================================
# ROTATION
# ==================================================

func update_rotation(delta: float) -> void:
	if face_target_during_combat and is_instance_valid(tracked_target):
		face_position(tracked_target.global_position, delta)
		return

	if velocity.length_squared() > 25.0:
		face_direction(velocity.normalized(), delta)


func face_position(position: Vector2, delta: float) -> void:
	var direction: Vector2 = global_position.direction_to(position)
	face_direction(direction, delta)


func face_direction(direction: Vector2, delta: float) -> void:
	if direction.length_squared() < 0.001:
		return

	var target_angle: float = direction.angle() + PI / 2.0

	rotation = rotate_toward(
		rotation,
		target_angle,
		rotation_speed * delta
	)
