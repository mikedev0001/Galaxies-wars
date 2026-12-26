
extends Node2D

# ============================================================
# GALACTIC FRONTIER - CRIMSON SQUADRON
# Advanced formation AI, radar registration, health and armor.
#
# FIGHTERS:
#   Group: crimson_fighters
#
# INTERCEPTORS:
#   Group: interception_ships
#
# COMBAT:
#   Formation orientation is captured once when combat starts.
#   Player rotation never rotates the enemy formation.
#   Enemies follow player POSITION only.
#
# COLLISION:
#   Enemy physics bodies have explicit collision exceptions
#   with player physics bodies.
#   AI also enforces a minimum player distance.
#
# DURABILITY:
#   Every ship has individual health and armor.
#   Armor absorbs damage before health.
# ============================================================


# ============================================================
# SIGNALS
# ============================================================

signal ship_damaged(
	ship: Node2D,
	health: float,
	armor: float,
	damage: float
)

signal ship_destroyed_signal(
	ship: Node2D,
	ship_name: String
)


# ============================================================
# REFERENCES
# ============================================================

@export_group("References")

@export var player_path: NodePath = NodePath("../PlayerShip")

@export var fighter_lead_path: NodePath = NodePath("FighterLead")
@export var fighter_left_path: NodePath = NodePath("FighterLeft")
@export var fighter_right_path: NodePath = NodePath("FighterRight")

@export var interceptor_left_path: NodePath = NodePath("InterceptorLeft")
@export var interceptor_right_path: NodePath = NodePath("InterceptorRight")


# ============================================================
# STATE
# ============================================================

enum SquadronState {
	PATROL,
	COMBAT,
	REGROUP
}

var current_state: int = SquadronState.PATROL

var player: Node2D

var ships: Array[Node2D] = []

var ship_velocities: Array[Vector2] = []
var ship_angular_velocities: Array[float] = []

# IMPORTANT:
# This is an array, not a signal.
# The signal is named ship_destroyed_signal.

var ship_destroyed_flags: Array[bool] = []

var ship_health: Array[float] = []
var ship_armor: Array[float] = []

var ship_max_health: Array[float] = []
var ship_max_armor: Array[float] = []


# ============================================================
# RADAR GROUPS
# ============================================================

const SQUADRON_CONTROLLER_GROUP: StringName = &"crimson_squadron_controller"
const FIGHTER_RADAR_GROUP: StringName = &"crimson_fighters"
const INTERCEPTOR_RADAR_GROUP: StringName = &"interception_ships"


# ============================================================
# DURABILITY
# ============================================================

@export_group("Fighter Durability")

@export var fighter_max_health: float = 220.0
@export var fighter_max_armor: float = 160.0


@export_group("Interceptor Durability")

@export var interceptor_max_health: float = 120.0
@export var interceptor_max_armor: float = 80.0


# ============================================================
# FORMATIONS
# ============================================================

var patrol_offsets: Array[Vector2] = [
	Vector2(0.0, -200.0),
	Vector2(-180.0, 0.0),
	Vector2(180.0, 0.0),
	Vector2(-110.0, 210.0),
	Vector2(110.0, 210.0)
]


# Combat positions relative to the direction captured
# when combat starts.
#
# 0: Fighter Lead - Front
# 1: Fighter Left - Front Left
# 2: Fighter Right - Front Right
# 3: Interceptor Left - Rear Left
# 4: Interceptor Right - Rear Right

var combat_slot_offsets: Array[Vector2] = [
	Vector2(0.0, -700.0),
	Vector2(-560.0, -250.0),
	Vector2(560.0, -250.0),
	Vector2(-460.0, 460.0),
	Vector2(460.0, 460.0)
]


# Captured once at combat entry.
# Never updated during combat.

var combat_formation_rotation: float = 0.0


# ============================================================
# PATROL
# ============================================================

@export_group("Patrol")

@export var patrol_min_speed: float = 145.0
@export var patrol_max_speed: float = 195.0

@export var patrol_acceleration: float = 100.0
@export var patrol_turn_speed: float = 0.42

@export var patrol_direction_change_min: float = 4.0
@export var patrol_direction_change_max: float = 8.0

var patrol_velocity: Vector2 = Vector2.ZERO

var patrol_heading: Vector2 = Vector2.UP
var patrol_target_heading: Vector2 = Vector2.UP

var patrol_target_speed: float = 170.0
var patrol_direction_timer: float = 0.0

var patrol_angular_velocity: float = 0.0


# ============================================================
# DETECTION
# ============================================================

@export_group("Detection")

@export var detection_range: float = 900.0
@export var tracking_range: float = 1800.0

@export var detection_update_interval: float = 0.20
@export var lost_player_grace_time: float = 7.0

var detection_timer: float = 0.0
var lost_player_timer: float = 0.0


# ============================================================
# PLAYER TRACKING
# ============================================================

@export_group("Player Tracking")

@export var player_velocity_smoothing: float = 8.0

var player_velocity: Vector2 = Vector2.ZERO

var previous_player_position: Vector2 = Vector2.ZERO
var has_player_sample: bool = false


# ============================================================
# COMBAT MOVEMENT
# ============================================================

@export_group("Combat Movement")

@export var formation_response: float = 1.9
@export var maximum_formation_speed: float = 520.0

@export var formation_acceleration: float = 480.0
@export var formation_deceleration: float = 650.0

@export var minimum_enemy_separation: float = 220.0
@export var enemy_separation_strength: float = 0.35


# ============================================================
# PLAYER COLLISION PROTECTION
# ============================================================

@export_group("Player Collision Protection")

@export var minimum_player_distance: float = 560.0
@export var emergency_escape_speed: float = 260.0

@export var patrol_player_margin: float = 40.0

@export var collision_audit_interval: float = 1.0

var collision_audit_timer: float = 0.0


# ============================================================
# SHIP ROTATION
# ============================================================

@export_group("Ship Rotation")

# Assumes ship sprites face UP.

@export var ship_forward_angle_offset: float = PI / 2.0

@export var maximum_turn_speed: float = 2.4
@export var turn_acceleration: float = 5.0
@export var turn_response: float = 3.0


# ============================================================
# REGROUPING
# ============================================================

@export_group("Regrouping")

@export var regroup_speed: float = 320.0
@export var regroup_acceleration: float = 380.0

@export var regroup_response: float = 2.0

@export var regroup_arrival_distance: float = 55.0
@export var regroup_velocity_tolerance: float = 90.0


# ============================================================
# RANDOMNESS
# ============================================================

var rng: RandomNumberGenerator = RandomNumberGenerator.new()


# ============================================================
# INITIALIZATION
# ============================================================

func _ready() -> void:

	rng.randomize()

	add_to_group(SQUADRON_CONTROLLER_GROUP)

	player = resolve_player()

	ships.clear()

	ships.append(get_node_or_null(fighter_lead_path) as Node2D)
	ships.append(get_node_or_null(fighter_left_path) as Node2D)
	ships.append(get_node_or_null(fighter_right_path) as Node2D)

	ships.append(get_node_or_null(interceptor_left_path) as Node2D)
	ships.append(get_node_or_null(interceptor_right_path) as Node2D)

	if not validate_ships():

		set_physics_process(false)
		return

	for i in range(ships.size()):

		var ship: Node2D = ships[i]

		ship.position = patrol_offsets[i]
		ship.rotation = 0.0

		# This controller owns ship movement.
		ship.set_physics_process(false)

		# Stop RigidBody2D ships from independently moving.

		if ship is RigidBody2D:

			var rigid_ship: RigidBody2D = ship as RigidBody2D

			rigid_ship.freeze = true
			rigid_ship.sleeping = true

		ship_velocities.append(Vector2.ZERO)
		ship_angular_velocities.append(0.0)

		ship_destroyed_flags.append(false)

		# Register radar groups and initialize durability.

		register_ship(i)
		initialize_ship_durability(i)

	patrol_heading = Vector2.UP.rotated(global_rotation)
	patrol_target_heading = patrol_heading

	patrol_target_speed = rng.randf_range(
		patrol_min_speed,
		patrol_max_speed
	)

	patrol_direction_timer = 3.0

	enforce_player_collision_exceptions()

	collision_audit_timer = collision_audit_interval


# ============================================================
# VALIDATION
# ============================================================

func validate_ships() -> bool:

	if ships.size() != 5:

		push_error(
			"CRIMSON SQUADRON: Expected exactly five ships."
		)

		return false

	for i in range(ships.size()):

		if ships[i] == null:

			push_error(
				"CRIMSON SQUADRON: Missing ship at index %d." % i
			)

			return false

	return true


func resolve_player() -> Node2D:

	var found: Node = get_node_or_null(player_path)

	if found is Node2D:
		return found as Node2D

	var group_player: Node = get_tree().get_first_node_in_group("player")

	if group_player is Node2D:
		return group_player as Node2D

	return null


func player_is_valid() -> bool:

	return player != null and is_instance_valid(player)


func ship_is_alive(index: int) -> bool:

	if index < 0 or index >= ships.size():
		return false

	if index >= ship_destroyed_flags.size():
		return false

	if ship_destroyed_flags[index]:
		return false

	return is_instance_valid(ships[index])


# ============================================================
# RADAR REGISTRATION
# ============================================================

func register_ship(index: int) -> void:

	if index < 0 or index >= ships.size():
		return

	var ship: Node2D = ships[index]

	if not is_instance_valid(ship):
		return

	# Ensure each ship belongs to the correct radar group.

	if index <= 2:

		ship.remove_from_group(INTERCEPTOR_RADAR_GROUP)

		if not ship.is_in_group(FIGHTER_RADAR_GROUP):
			ship.add_to_group(FIGHTER_RADAR_GROUP)

	else:

		ship.remove_from_group(FIGHTER_RADAR_GROUP)

		if not ship.is_in_group(INTERCEPTOR_RADAR_GROUP):
			ship.add_to_group(INTERCEPTOR_RADAR_GROUP)

	ship.set_meta("squadron_ship_index", index)
	ship.set_meta(
		"squadron_controller_group",
		SQUADRON_CONTROLLER_GROUP
	)


func refresh_radar_registration() -> void:

	for i in range(ships.size()):

		if ship_is_alive(i):
			register_ship(i)


# ============================================================
# DURABILITY INITIALIZATION
# ============================================================

func initialize_ship_durability(index: int) -> void:

	var max_health: float
	var max_armor: float

	if index <= 2:

		max_health = fighter_max_health
		max_armor = fighter_max_armor

	else:

		max_health = interceptor_max_health
		max_armor = interceptor_max_armor

	ship_max_health.append(max_health)
	ship_max_armor.append(max_armor)

	ship_health.append(max_health)
	ship_armor.append(max_armor)

	update_ship_vitals_metadata(index)


func update_ship_vitals_metadata(index: int) -> void:

	if not ship_is_alive(index):
		return

	var ship: Node2D = ships[index]

	ship.set_meta("health", ship_health[index])
	ship.set_meta("armor", ship_armor[index])

	ship.set_meta("max_health", ship_max_health[index])
	ship.set_meta("max_armor", ship_max_armor[index])

	ship.set_meta("is_destroyed", false)


# ============================================================
# DAMAGE SYSTEM
# ============================================================

# Call this from your projectile hit code.
#
# target can be:
# - Fighter or Interceptor root.
# - CollisionObject2D inside a ship.
# - Area2D inside a ship.
#
# Armor absorbs damage first.
# Remaining damage reduces health.

func apply_damage_to_ship(
	target: Node,
	damage_amount: float
) -> bool:

	if target == null:
		return false

	if damage_amount <= 0.0:
		return false

	var index: int = find_ship_index(target)

	if index < 0:
		return false

	if not ship_is_alive(index):
		return false

	var remaining_damage: float = damage_amount

	# Armor absorbs incoming damage.

	var absorbed_damage: float = minf(
		ship_armor[index],
		remaining_damage
	)

	ship_armor[index] -= absorbed_damage
	remaining_damage -= absorbed_damage

	# Remaining damage reaches health.

	if remaining_damage > 0.0:

		ship_health[index] = maxf(
			0.0,
			ship_health[index] - remaining_damage
		)

	update_ship_vitals_metadata(index)

	ship_damaged.emit(
		ships[index],
		ship_health[index],
		ship_armor[index],
		damage_amount
	)

	if ship_health[index] <= 0.0:

		destroy_ship(index)

	return true


func damage_ship(
	target: Node,
	damage_amount: float
) -> bool:

	return apply_damage_to_ship(target, damage_amount)


# ============================================================
# FIND SHIP FROM HIT NODE
# ============================================================

func find_ship_index(target: Node) -> int:

	var current: Node = target

	while current != null:

		for i in range(ships.size()):

			if current == ships[i]:
				return i

		current = current.get_parent()

	return -1


# ============================================================
# GET SHIP VITALS
# ============================================================

func get_ship_vitals(target: Node) -> Dictionary:

	var index: int = find_ship_index(target)

	if index < 0:
		return {}

	if not ship_is_alive(index):
		return {}

	return {
		"health": ship_health[index],
		"max_health": ship_max_health[index],
		"armor": ship_armor[index],
		"max_armor": ship_max_armor[index],
		"destroyed": ship_destroyed_flags[index]
	}


func get_ship_vitals_by_index(index: int) -> Dictionary:

	if not ship_is_alive(index):
		return {}

	return {
		"health": ship_health[index],
		"max_health": ship_max_health[index],
		"armor": ship_armor[index],
		"max_armor": ship_max_armor[index],
		"destroyed": ship_destroyed_flags[index]
	}


# ============================================================
# SHIP DESTRUCTION
# ============================================================

func destroy_ship(index: int) -> void:

	if index < 0 or index >= ships.size():
		return

	if not ship_is_alive(index):
		return

	var ship: Node2D = ships[index]

	# Set the flag before any other operations.

	ship_destroyed_flags[index] = true
	ship_health[index] = 0.0

	# Remove from both radar groups.

	ship.remove_from_group(FIGHTER_RADAR_GROUP)
	ship.remove_from_group(INTERCEPTOR_RADAR_GROUP)

	ship.set_meta("health", 0.0)
	ship.set_meta("armor", ship_armor[index])
	ship.set_meta("is_destroyed", true)

	# Emit the SIGNAL, not the boolean array.

	ship_destroyed_signal.emit(
		ship,
		ship.name
	)

	disable_ship_collisions(ship)

	ship.hide()
	ship.queue_free()


func disable_ship_collisions(node: Node) -> void:

	if node is CollisionShape2D:

		var collision_shape: CollisionShape2D = (
			node as CollisionShape2D
		)

		collision_shape.set_deferred("disabled", true)

	if node is CollisionPolygon2D:

		var collision_polygon: CollisionPolygon2D = (
			node as CollisionPolygon2D
		)

		collision_polygon.set_deferred("disabled", true)

	if node is CollisionObject2D:

		var collision_object: CollisionObject2D = (
			node as CollisionObject2D
		)

		collision_object.set_deferred("collision_layer", 0)
		collision_object.set_deferred("collision_mask", 0)

	for child in node.get_children():

		disable_ship_collisions(child)


# ============================================================
# MAIN PHYSICS LOOP
# ============================================================

func _physics_process(delta: float) -> void:

	if not player_is_valid():
		player = resolve_player()

	update_player_motion(delta)

	collision_audit_timer -= delta

	if collision_audit_timer <= 0.0:

		enforce_player_collision_exceptions()
		refresh_radar_registration()

		collision_audit_timer = collision_audit_interval

	match current_state:

		SquadronState.PATROL:

			if should_enter_combat():
				enter_combat()
			else:
				update_patrol(delta)

		SquadronState.COMBAT:

			update_combat_tracking(delta)

			if current_state == SquadronState.COMBAT:
				update_combat_movement(delta)

		SquadronState.REGROUP:

			if should_enter_combat():
				enter_combat()
			else:
				update_regroup(delta)


# ============================================================
# PLAYER COLLISION EXCEPTIONS
# ============================================================

func enforce_player_collision_exceptions() -> void:

	if not player_is_valid():
		return

	var player_bodies: Array[PhysicsBody2D] = []

	collect_physics_bodies(player, player_bodies)

	if player_bodies.is_empty():
		return

	for i in range(ships.size()):

		if not ship_is_alive(i):
			continue

		var enemy_bodies: Array[PhysicsBody2D] = []

		collect_physics_bodies(ships[i], enemy_bodies)

		for enemy_body in enemy_bodies:

			for player_body in player_bodies:

				if enemy_body == player_body:
					continue

				enemy_body.add_collision_exception_with(player_body)
				player_body.add_collision_exception_with(enemy_body)


func collect_physics_bodies(
	node: Node,
	output: Array[PhysicsBody2D]
) -> void:

	if node is PhysicsBody2D:
		output.append(node as PhysicsBody2D)

	for child in node.get_children():
		collect_physics_bodies(child, output)


# ============================================================
# PLAYER POSITION TRACKING
# ============================================================

func update_player_motion(delta: float) -> void:

	if not player_is_valid():

		player_velocity = Vector2.ZERO
		has_player_sample = false

		return

	if not has_player_sample:

		previous_player_position = player.global_position
		player_velocity = Vector2.ZERO

		has_player_sample = true

		return

	var safe_delta: float = maxf(delta, 0.0001)

	var measured_velocity: Vector2 = (
		player.global_position - previous_player_position
	) / safe_delta

	var smoothing: float = clampf(
		delta * player_velocity_smoothing,
		0.0,
		1.0
	)

	player_velocity = player_velocity.lerp(
		measured_velocity,
		smoothing
	)

	previous_player_position = player.global_position


# ============================================================
# DETECTION
# ============================================================

func should_enter_combat() -> bool:

	if not player_is_valid():
		return false

	detection_timer -= get_physics_process_delta_time()

	if detection_timer > 0.0:
		return emergency_proximity_check()

	detection_timer = detection_update_interval

	# Only interceptors initiate normal detection.

	for i in [3, 4]:

		if not ship_is_alive(i):
			continue

		var distance: float = ships[i].global_position.distance_to(
			player.global_position
		)

		if distance <= detection_range:
			return true

	return emergency_proximity_check()


func emergency_proximity_check() -> bool:

	if not player_is_valid():
		return false

	var emergency_detection_distance: float = (
		minimum_player_distance + 220.0
	)

	for i in range(ships.size()):

		if not ship_is_alive(i):
			continue

		var distance: float = ships[i].global_position.distance_to(
			player.global_position
		)

		if distance <= emergency_detection_distance:
			return true

	return false


# ============================================================
# ENTER COMBAT
# ============================================================

func enter_combat() -> void:

	if not player_is_valid():
		return

	current_state = SquadronState.COMBAT

	lost_player_timer = 0.0

	# Capture initial orientation ONCE.
	# Do not change this during combat.

	combat_formation_rotation = player.global_rotation

	var world_parent: Node = get_parent()

	for i in range(ships.size()):

		if not ship_is_alive(i):
			continue

		var ship: Node2D = ships[i]

		if ship.get_parent() != world_parent:
			ship.reparent(world_parent, true)

		var world_offset: Vector2 = (
			ship.global_position - global_position
		)

		var rotational_velocity: Vector2 = Vector2(
			-patrol_angular_velocity * world_offset.y,
			patrol_angular_velocity * world_offset.x
		)

		ship_velocities[i] = patrol_velocity + rotational_velocity
		ship_angular_velocities[i] = 0.0

	enforce_player_collision_exceptions()
	refresh_radar_registration()


# ============================================================
# COMBAT TRACKING
# ============================================================

func update_combat_tracking(delta: float) -> void:

	if not player_is_valid():

		lost_player_timer += delta

		if lost_player_timer >= lost_player_grace_time:
			begin_regroup()

		return

	var nearest_distance: float = INF

	for i in range(ships.size()):

		if not ship_is_alive(i):
			continue

		var distance: float = ships[i].global_position.distance_to(
			player.global_position
		)

		nearest_distance = minf(nearest_distance, distance)

	if nearest_distance <= tracking_range:

		lost_player_timer = 0.0

	else:

		lost_player_timer += delta

	if lost_player_timer >= lost_player_grace_time:
		begin_regroup()


# ============================================================
# COMBAT MOVEMENT
#
# Formation follows player POSITION only.
# Player rotation does not change enemy positions.
# ============================================================

func update_combat_movement(delta: float) -> void:

	if not player_is_valid():
		return

	var future_player_position: Vector2 = (
		player.global_position + player_velocity * delta
	)

	for i in range(ships.size()):

		if not ship_is_alive(i):
			continue

		var ship: Node2D = ships[i]

		# Fixed combat formation orientation.

		var world_offset: Vector2 = (
			combat_slot_offsets[i].rotated(
				combat_formation_rotation
			)
		)

		var target_position: Vector2 = (
			future_player_position + world_offset
		)

		target_position = apply_enemy_separation(
			i,
			target_position
		)

		target_position = keep_target_outside_player(
			target_position,
			i,
			future_player_position
		)

		# Inherit player translation only.

		var target_velocity: Vector2 = player_velocity

		var position_error: Vector2 = (
			target_position - ship.global_position
		)

		var desired_velocity: Vector2 = (
			target_velocity + position_error * formation_response
		)

		desired_velocity = desired_velocity.limit_length(
			maximum_formation_speed
		)

		var current_velocity: Vector2 = ship_velocities[i]

		var movement_rate: float = formation_acceleration

		if desired_velocity.length() < current_velocity.length():
			movement_rate = formation_deceleration

		current_velocity = current_velocity.move_toward(
			desired_velocity,
			movement_rate * delta
		)

		var next_position: Vector2 = (
			ship.global_position + current_velocity * delta
		)

		next_position = enforce_ship_player_distance(
			i,
			next_position,
			current_velocity,
			delta
		)

		current_velocity = ship_velocities[i]

		ship.global_position = next_position
		ship_velocities[i] = current_velocity

		# Enemy turns toward player's actual position.
		# This does not rotate the formation.

		turn_ship_toward_player(i, delta)


# ============================================================
# TARGET PLAYER DISTANCE
# ============================================================

func keep_target_outside_player(
	target_position: Vector2,
	ship_index: int,
	reference_player_position: Vector2
) -> Vector2:

	var safe_distance: float = minimum_player_distance + 12.0

	var offset: Vector2 = (
		target_position - reference_player_position
	)

	if offset.length() >= safe_distance:
		return target_position

	var direction: Vector2 = get_safe_direction(
		offset,
		ship_index
	)

	return reference_player_position + direction * safe_distance


# ============================================================
# ENEMY SEPARATION
# ============================================================

func apply_enemy_separation(
	ship_index: int,
	target_position: Vector2
) -> Vector2:

	var correction: Vector2 = Vector2.ZERO

	for other_index in range(ships.size()):

		if other_index == ship_index:
			continue

		if not ship_is_alive(other_index):
			continue

		var difference: Vector2 = (
			target_position - ships[other_index].global_position
		)

		var distance: float = difference.length()

		if distance <= 0.001:
			continue

		if distance < minimum_enemy_separation:

			var strength: float = (
				minimum_enemy_separation - distance
			)

			correction += (
				difference.normalized()
				* strength
				* enemy_separation_strength
			)

	return target_position + correction


# ============================================================
# PLAYER DISTANCE ENFORCEMENT
# ============================================================

func enforce_ship_player_distance(
	ship_index: int,
	candidate_position: Vector2,
	ship_velocity: Vector2,
	delta: float
) -> Vector2:

	if not player_is_valid():

		ship_velocities[ship_index] = ship_velocity

		return candidate_position

	var future_player_position: Vector2 = (
		player.global_position + player_velocity * delta
	)

	var difference: Vector2 = (
		candidate_position - future_player_position
	)

	var distance: float = difference.length()

	var safe_distance: float = minimum_player_distance + 12.0

	if distance >= safe_distance:

		ship_velocities[ship_index] = ship_velocity

		return candidate_position

	var direction: Vector2 = get_safe_direction(
		difference,
		ship_index
	)

	var safe_position: Vector2 = (
		future_player_position + direction * safe_distance
	)

	# Remove velocity directed toward player.

	var relative_velocity: Vector2 = (
		ship_velocity - player_velocity
	)

	var inward_speed: float = relative_velocity.dot(direction)

	if inward_speed < 0.0:

		relative_velocity -= direction * inward_speed

	# Add escape speed if the ship is dangerously close.

	if distance < minimum_player_distance * 0.80:

		var outward_speed: float = relative_velocity.dot(direction)

		if outward_speed < emergency_escape_speed:

			relative_velocity += (
				direction * (emergency_escape_speed - outward_speed)
			)

	ship_velocity = player_velocity + relative_velocity

	ship_velocities[ship_index] = ship_velocity

	return safe_position


# ============================================================
# SAFE DIRECTION
# ============================================================

func get_safe_direction(
	difference: Vector2,
	ship_index: int
) -> Vector2:

	if difference.length_squared() > 0.001:
		return difference.normalized()

	var fallback: Vector2 = combat_slot_offsets[ship_index]

	if fallback.length_squared() < 0.001:
		fallback = Vector2.RIGHT

	return fallback.normalized().rotated(
		combat_formation_rotation
	)


# ============================================================
# SHIP ROTATION
# ============================================================

func turn_ship_toward_player(
	ship_index: int,
	delta: float
) -> void:

	if not player_is_valid():
		return

	var ship: Node2D = ships[ship_index]

	var direction: Vector2 = (
		player.global_position - ship.global_position
	)

	if direction.length_squared() < 0.001:
		return

	var target_angle: float = (
		direction.angle() + ship_forward_angle_offset
	)

	turn_ship_toward_angle(
		ship_index,
		target_angle,
		delta
	)


func turn_ship_toward_angle(
	ship_index: int,
	target_angle: float,
	delta: float
) -> void:

	if not ship_is_alive(ship_index):
		return

	var ship: Node2D = ships[ship_index]

	var angle_error: float = wrapf(
		target_angle - ship.global_rotation,
		-PI,
		PI
	)

	var desired_angular_velocity: float = clampf(
		angle_error * turn_response,
		-maximum_turn_speed,
		maximum_turn_speed
	)

	var current_angular_velocity: float = (
		ship_angular_velocities[ship_index]
	)

	current_angular_velocity = move_toward(
		current_angular_velocity,
		desired_angular_velocity,
		turn_acceleration * delta
	)

	ship_angular_velocities[ship_index] = current_angular_velocity

	ship.global_rotation += current_angular_velocity * delta


# ============================================================
# PATROL
# ============================================================

func update_patrol(delta: float) -> void:

	patrol_direction_timer -= delta

	if patrol_direction_timer <= 0.0:

		var random_turn: float = rng.randf_range(-0.95, 0.95)

		patrol_target_heading = patrol_heading.rotated(
			random_turn
		).normalized()

		patrol_target_speed = rng.randf_range(
			patrol_min_speed,
			patrol_max_speed
		)

		patrol_direction_timer = rng.randf_range(
			patrol_direction_change_min,
			patrol_direction_change_max
		)

	var heading_error: float = wrapf(
		patrol_target_heading.angle() - patrol_heading.angle(),
		-PI,
		PI
	)

	var heading_step: float = clampf(
		heading_error,
		-patrol_turn_speed * delta,
		patrol_turn_speed * delta
	)

	patrol_heading = patrol_heading.rotated(
		heading_step
	).normalized()

	var desired_velocity: Vector2 = (
		patrol_heading * patrol_target_speed
	)

	patrol_velocity = patrol_velocity.move_toward(
		desired_velocity,
		patrol_acceleration * delta
	)

	var old_rotation: float = global_rotation

	var target_rotation: float = (
		patrol_heading.angle() + ship_forward_angle_offset
	)

	var new_rotation: float = rotate_toward(
		global_rotation,
		target_rotation,
		patrol_turn_speed * delta
	)

	var next_position: Vector2 = (
		global_position + patrol_velocity * delta
	)

	next_position = enforce_patrol_player_clearance(
		next_position,
		new_rotation,
		delta
	)

	global_rotation = new_rotation
	global_position = next_position

	patrol_angular_velocity = wrapf(
		new_rotation - old_rotation,
		-PI,
		PI
	) / maxf(delta, 0.0001)


# ============================================================
# PATROL PLAYER CLEARANCE
# ============================================================

func enforce_patrol_player_clearance(
	candidate_root_position: Vector2,
	candidate_root_rotation: float,
	delta: float
) -> Vector2:

	if not player_is_valid():
		return candidate_root_position

	var future_player_position: Vector2 = (
		player.global_position + player_velocity * delta
	)

	var required_distance: float = (
		minimum_player_distance + patrol_player_margin
	)

	for _pass_index in range(5):

		for i in range(patrol_offsets.size()):

			if not ship_is_alive(i):
				continue

			var ship_offset: Vector2 = patrol_offsets[i].rotated(
				candidate_root_rotation
			)

			var predicted_ship_position: Vector2 = (
				candidate_root_position + ship_offset
			)

			var difference: Vector2 = (
				predicted_ship_position - future_player_position
			)

			var distance: float = difference.length()

			if distance >= required_distance:
				continue

			var direction: Vector2 = get_safe_direction(
				difference,
				i
			)

			candidate_root_position += (
				direction * (required_distance - distance)
			)

	return candidate_root_position


# ============================================================
# REGROUPING
# ============================================================

func begin_regroup() -> void:

	if current_state == SquadronState.REGROUP:
		return

	current_state = SquadronState.REGROUP

	lost_player_timer = 0.0


func update_regroup(delta: float) -> void:

	var safe_root_position: Vector2 = enforce_patrol_player_clearance(
		global_position,
		global_rotation,
		delta
	)

	global_position = global_position.move_toward(
		safe_root_position,
		regroup_speed * delta
	)

	for i in range(ships.size()):

		if not ship_is_alive(i):
			continue

		var ship: Node2D = ships[i]

		if ship.get_parent() == self:
			continue

		var target_position: Vector2 = to_global(
			patrol_offsets[i]
		)

		var error: Vector2 = (
			target_position - ship.global_position
		)

		var desired_velocity: Vector2 = (
			error * regroup_response
		)

		desired_velocity = desired_velocity.limit_length(
			regroup_speed
		)

		var current_velocity: Vector2 = ship_velocities[i]

		var rate: float = regroup_acceleration

		if desired_velocity.length() < current_velocity.length():
			rate = formation_deceleration

		current_velocity = current_velocity.move_toward(
			desired_velocity,
			rate * delta
		)

		var next_position: Vector2 = (
			ship.global_position + current_velocity * delta
		)

		next_position = enforce_ship_player_distance(
			i,
			next_position,
			current_velocity,
			delta
		)

		current_velocity = ship_velocities[i]

		ship.global_position = next_position
		ship_velocities[i] = current_velocity

		if current_velocity.length() > 10.0:

			var movement_angle: float = (
				current_velocity.angle()
				+ ship_forward_angle_offset
			)

			turn_ship_toward_angle(
				i,
				movement_angle,
				delta
			)

		var arrival_distance: float = ship.global_position.distance_to(
			target_position
		)

		var player_distance: float = INF

		if player_is_valid():

			player_distance = ship.global_position.distance_to(
				player.global_position
			)

		if (
			arrival_distance <= regroup_arrival_distance
			and current_velocity.length() <= regroup_velocity_tolerance
			and player_distance > minimum_player_distance + patrol_player_margin
		):

			ship.reparent(self, true)

			ship.position = patrol_offsets[i]
			ship.rotation = 0.0

			ship_velocities[i] = Vector2.ZERO
			ship_angular_velocities[i] = 0.0

	if all_ships_regrouped():
		finish_regrouping()


func all_ships_regrouped() -> bool:

	for i in range(ships.size()):

		if not ship_is_alive(i):
			continue

		if ships[i].get_parent() != self:
			return false

	return true


# ============================================================
# FINISH REGROUPING
# ============================================================

func finish_regrouping() -> void:

	current_state = SquadronState.PATROL

	patrol_velocity = Vector2.ZERO
	patrol_angular_velocity = 0.0

	patrol_heading = Vector2.UP.rotated(
		global_rotation
	)

	patrol_target_heading = patrol_heading

	patrol_target_speed = rng.randf_range(
		patrol_min_speed,
		patrol_max_speed
	)

	patrol_direction_timer = 3.0

	lost_player_timer = 0.0

	for i in range(ships.size()):

		if not ship_is_alive(i):
			continue

		ship_velocities[i] = Vector2.ZERO
		ship_angular_velocities[i] = 0.0

	enforce_player_collision_exceptions()
	refresh_radar_registration()
