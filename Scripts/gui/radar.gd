
extends Control

@export_group("Radar Settings")
@export var radar_range: float = 5000.0
@export var radar_margin: float = 8.0
@export var sweep_speed: float = 0.8

@export_group("Radar Colors")
@export var background_color: Color = Color("#071522")
@export var ring_color: Color = Color("#24566A")
@export var grid_color: Color = Color("#18394B")
@export var asteroid_color: Color = Color("#48DDF5")
@export var enemy_color: Color = Color("#FF304F")
@export var player_color: Color = Color.WHITE
@export var sweep_color: Color = Color(0.15, 0.8, 1.0, 0.10)

var detection_system: Node2D = null
var sweep_angle: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_scanner(scanner: Node2D) -> void:
	detection_system = scanner
	queue_redraw()


func _process(delta: float) -> void:
	sweep_angle = fmod(sweep_angle + sweep_speed * delta, TAU)
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - radar_margin

	if radius <= 0.0:
		return

	draw_circle(center, radius, background_color)

	# Radar rings
	for i: int in range(1, 4):
		var ring_radius: float = radius * float(i) / 3.0
		draw_arc(center, ring_radius, 0.0, TAU, 96, ring_color, 1.0, true)

	# Grid
	draw_line(
		Vector2(center.x - radius, center.y),
		Vector2(center.x + radius, center.y),
		grid_color, 1.0
	)

	draw_line(
		Vector2(center.x, center.y - radius),
		Vector2(center.x, center.y + radius),
		grid_color, 1.0
	)

	var diagonal: float = radius * 0.7071

	draw_line(
		center - Vector2(diagonal, diagonal),
		center + Vector2(diagonal, diagonal),
		grid_color, 1.0
	)

	draw_line(
		center + Vector2(-diagonal, diagonal),
		center + Vector2(diagonal, -diagonal),
		grid_color, 1.0
	)

	draw_sweep(center, radius)
	draw_player(center)
	draw_contacts(center, radius)


func draw_sweep(center: Vector2, radius: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	points.append(center)

	var segments: int = 20
	var sweep_width: float = 0.35

	for i: int in range(segments + 1):
		var angle: float = sweep_angle - sweep_width * (
			float(i) / float(segments)
		)

		points.append(
			center + Vector2(cos(angle), sin(angle)) * radius
		)

	draw_colored_polygon(points, sweep_color)

	var end_point: Vector2 = center + Vector2(
		cos(sweep_angle),
		sin(sweep_angle)
	) * radius

	draw_line(center, end_point, asteroid_color, 1.2)


func draw_player(center: Vector2) -> void:
	var points: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -6.0),
		center + Vector2(5.0, 5.0),
		center + Vector2(0.0, 3.0),
		center + Vector2(-5.0, 5.0)
	])

	draw_colored_polygon(points, player_color)


func draw_contacts(center: Vector2, radius: float) -> void:
	if not is_instance_valid(detection_system):
		return

	if not detection_system.has_method("get_detected_contacts"):
		return

	var ship_value: Variant = detection_system.get("ship")

	if not (ship_value is Node2D):
		return

	var ship: Node2D = ship_value as Node2D

	var contacts: Array[Dictionary] = (
		detection_system.get_detected_contacts()
	)

	if radar_range <= 0.0:
		return

	for contact: Dictionary in contacts:
		var target_value: Variant = contact.get("target")

		if not (target_value is Node2D):
			continue

		var target: Node2D = target_value as Node2D

		if not is_instance_valid(target):
			continue

		var relative_position: Vector2 = (
			target.global_position - ship.global_position
		)

		var distance: float = relative_position.length()

		if distance > radar_range:
			continue

		var marker_position: Vector2 = (
			center + (relative_position / radar_range) * radius
		)

		var contact_type: String = str(contact.get("type", "asteroid"))

		match contact_type:
			"mothership":
				draw_mothership_marker(marker_position)

			"interceptor":
				draw_interceptor_marker(marker_position)

			_:
				draw_asteroid_marker(marker_position)


func draw_asteroid_marker(position: Vector2) -> void:
	draw_circle(position, 3.0, asteroid_color)


func draw_interceptor_marker(position: Vector2) -> void:
	draw_circle(position, 3.5, enemy_color)
	draw_arc(
		position,
		5.5,
		0.0,
		TAU,
		20,
		Color(enemy_color, 0.55),
		1.0
	)


func draw_mothership_marker(position: Vector2) -> void:
	draw_circle(position, 6.0, enemy_color)

	draw_arc(
		position,
		9.0,
		0.0,
		TAU,
		32,
		enemy_color,
		1.5
	)
