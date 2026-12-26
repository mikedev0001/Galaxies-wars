
extends Area2D

# ============================================================
# GALACTIC FRONTIER - PLAYER ROCKET
# Propulsion / Collision / Explosion
# ============================================================


# -------------------- MOVEMENT ------------------------------

@export_group("Movement")
@export var speed: float = 850.0
@export var lifetime: float = 15.0
@export var inherit_ship_velocity: bool = true


# -------------------- DAMAGE --------------------------------

@export_group("Damage")
@export var damage: float = 100.0
@export var explosion_radius: float = 90.0

# Set this to the enemy collision layers.
# Use all layers temporarily if you are unsure which layer enemies use.
@export_flags_2d_physics var target_collision_mask: int = 1


# -------------------- VISUALS -------------------------------

@export_group("Visuals")
@export var explosion_duration: float = 0.35
@export var exhaust_length: float = 13.0


# -------------------- STATE ---------------------------------

var direction: Vector2 = Vector2.UP
var projectile_velocity: Vector2 = Vector2.ZERO

var source: Node2D = null
var direct_impact_target: Node = null

var life_remaining: float = 0.0
var explosion_elapsed: float = 0.0

var configured: bool = false
var exploded: bool = false


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	collision_layer = 0
	collision_mask = 0

	monitoring = false
	monitorable = false

	life_remaining = lifetime

	queue_redraw()


# ============================================================
# CONFIGURATION
# ============================================================

func configure(
	launch_rotation: float,
	launch_speed: float,
	launch_damage: float,
	source_node: Node2D
) -> void:
	direction = Vector2.UP.rotated(launch_rotation).normalized()

	speed = launch_speed
	damage = launch_damage
	source = source_node

	global_rotation = launch_rotation

	projectile_velocity = direction * speed

	# Inherit the ship's existing movement.
	if inherit_ship_velocity and is_instance_valid(source):
		var inherited_velocity: Variant = source.get("ship_velocity")

		if inherited_velocity is Vector2:
			projectile_velocity += inherited_velocity

	configured = true


# ============================================================
# PHYSICS
# ============================================================

func _physics_process(delta: float) -> void:
	if exploded:
		explosion_elapsed += delta
		queue_redraw()

		if explosion_elapsed >= explosion_duration:
			queue_free()

		return

	if not configured:
		return

	life_remaining -= delta

	if life_remaining <= 0.0:
		queue_free()
		return

	move_rocket(delta)


# ============================================================
# ROCKET PROPULSION
# ============================================================

func move_rocket(delta: float) -> void:
	var start_position: Vector2 = global_position

	var end_position: Vector2 = (
		start_position + projectile_velocity * delta
	)

	# Detect collisions along the entire movement segment.
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		start_position,
		end_position,
		target_collision_mask,
		get_excluded_rids()
	)

	query.collide_with_bodies = true
	query.collide_with_areas = true

	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state

	var hit: Dictionary = space.intersect_ray(query)

	if not hit.is_empty():
		var collider: Variant = hit.get("collider")

		if collider is Node:
			var hit_node: Node = collider as Node

			if not is_source_or_player(hit_node):
				var impact_position: Variant = hit.get("position")

				if impact_position is Vector2:
					global_position = impact_position

				direct_impact_target = find_damage_target(hit_node)

				explode()
				return

	# No collision: continue forward.
	global_position = end_position


# ============================================================
# COLLISION EXCLUSION
# ============================================================

func get_excluded_rids() -> Array[RID]:
	var excluded: Array[RID] = []

	excluded.append(get_rid())

	# Exclude the player and collision objects belonging to the ship.
	if is_instance_valid(source):
		append_collision_objects(source, excluded)

	return excluded


func append_collision_objects(
	node: Node,
	excluded: Array[RID]
) -> void:
	if node is CollisionObject2D:
		var collision_object: CollisionObject2D = node as CollisionObject2D
		excluded.append(collision_object.get_rid())

	for child: Node in node.get_children():
		append_collision_objects(child, excluded)


func is_source_or_player(candidate: Node) -> bool:
	var current: Node = candidate

	while current != null:
		if is_instance_valid(source) and current == source:
			return true

		if current.is_in_group("player"):
			return true

		current = current.get_parent()

	return false


# ============================================================
# DAMAGE TARGET DISCOVERY
# ============================================================

func find_damage_target(collider: Node) -> Node:
	var current: Node = collider

	while current != null:
		if is_source_or_player(current):
			return null

		if current.has_method("take_damage"):
			return current

		current = current.get_parent()

	return null


# ============================================================
# EXPLOSION
# ============================================================

func explode() -> void:
	if exploded:
		return

	exploded = true

	set_physics_process(true)

	# Apply damage after the current physics query.
	call_deferred("_apply_explosion_damage")

	queue_redraw()


# ============================================================
# EXPLOSION DAMAGE
# ============================================================

func _apply_explosion_damage() -> void:
	if not is_inside_tree():
		return

	var damaged_targets: Dictionary = {}

	# Guarantee damage to the directly hit enemy.
	if is_instance_valid(direct_impact_target):
		apply_damage_once(
			direct_impact_target,
			damaged_targets
		)

	# Find additional enemies within the blast radius.
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = explosion_radius

	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()

	query.shape = circle
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = target_collision_mask

	query.collide_with_bodies = true
	query.collide_with_areas = true

	query.exclude = get_excluded_rids()

	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state

	var results: Array[Dictionary] = space.intersect_shape(
		query,
		64
	)

	for result: Dictionary in results:
		var collider: Variant = result.get("collider")

		if not collider is Node:
			continue

		var target: Node = find_damage_target(collider as Node)

		if not is_instance_valid(target):
			continue

		apply_damage_once(
			target,
			damaged_targets
		)


func apply_damage_once(
	target: Node,
	damaged_targets: Dictionary
) -> void:
	if not is_instance_valid(target):
		return

	if is_source_or_player(target):
		return

	var instance_id: int = target.get_instance_id()

	if damaged_targets.has(instance_id):
		return

	damaged_targets[instance_id] = true

	if target.has_method("take_damage"):
		target.call("take_damage", damage)


# ============================================================
# ROCKET VISUAL
# ============================================================

func _draw() -> void:
	if exploded:
		draw_explosion()
	else:
		draw_rocket()


func draw_rocket() -> void:
	# Engine exhaust.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-2.0, 7.0),
			Vector2(0.0, exhaust_length),
			Vector2(2.0, 7.0)
		]),
		Color("#E87538")
	)

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-1.0, 7.0),
			Vector2(0.0, exhaust_length * 0.75),
			Vector2(1.0, 7.0)
		]),
		Color("#FFD27A")
	)

	# Rear fins.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-3.0, 3.0),
			Vector2(-7.0, 10.0),
			Vector2(-3.0, 8.0)
		]),
		Color("#8299A8")
	)

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(3.0, 3.0),
			Vector2(7.0, 10.0),
			Vector2(3.0, 8.0)
		]),
		Color("#8299A8")
	)

	# Rocket body.
	draw_rect(
		Rect2(-3.0, -6.0, 6.0, 15.0),
		Color("#A8BBC5")
	)

	draw_rect(
		Rect2(-2.0, -5.0, 4.0, 12.0),
		Color("#D8E1E5")
	)

	draw_rect(
		Rect2(-3.0, 1.0, 6.0, 2.0),
		Color("#506B7B")
	)

	# Nose cone.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0.0, -14.0),
			Vector2(3.0, -6.0),
			Vector2(-3.0, -6.0)
		]),
		Color("#F2B85F")
	)

	draw_rect(
		Rect2(-1.0, -10.0, 2.0, 3.0),
		Color("#FFF0BA")
	)


# ============================================================
# EXPLOSION VISUAL
# ============================================================

func draw_explosion() -> void:
	var progress: float = clampf(
		explosion_elapsed / explosion_duration,
		0.0,
		1.0
	)

	var radius: float = lerpf(
		9.0,
		explosion_radius,
		progress
	)

	var alpha: float = 1.0 - progress

	# Outer blast.
	draw_circle(
		Vector2.ZERO,
		radius,
		Color(1.0, 0.36, 0.10, 0.10 * alpha)
	)

	# Inner blast.
	draw_circle(
		Vector2.ZERO,
		radius * 0.45,
		Color(1.0, 0.68, 0.22, 0.16 * alpha)
	)

	# Shockwave.
	draw_arc(
		Vector2.ZERO,
		radius,
		0.0,
		TAU,
		40,
		Color(1.0, 0.72, 0.38, 0.9 * alpha),
		2.0
	)

	draw_arc(
		Vector2.ZERO,
		radius * 0.65,
		0.0,
		TAU,
		32,
		Color(1.0, 0.42, 0.15, 0.55 * alpha),
		1.5
	)
