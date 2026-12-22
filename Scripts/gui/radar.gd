
extends Control

# GALACTIC FRONTIER - FORWARD COCKPIT RADAR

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
    sweep_angle = fmod(
        sweep_angle + sweep_speed * delta,
        PI
    )

    queue_redraw()


func _draw() -> void:
    var center: Vector2 = Vector2(
        size.x * 0.5,
        size.y - radar_margin
    )

    var radius: float = minf(
        size.x * 0.5 - radar_margin,
        size.y - radar_margin * 2.0
    )

    if radius <= 0.0:
        return

    draw_radar_background(center, radius)
    draw_radar_rings(center, radius)
    draw_radar_grid(center, radius)

    draw_sweep(center, radius)
    draw_contacts(center, radius)
    draw_player(center)


func draw_radar_background(
    center: Vector2,
    radius: float
) -> void:

    var points: PackedVector2Array = PackedVector2Array()

    points.append(center)

    var segments: int = 64

    for i: int in range(segments + 1):
        var angle: float = PI + PI * float(i) / float(segments)

        points.append(
            center + Vector2(cos(angle), sin(angle)) * radius
        )

    draw_colored_polygon(points, background_color)


func draw_radar_rings(
    center: Vector2,
    radius: float
) -> void:

    for i: int in range(1, 4):
        var ring_radius: float = radius * float(i) / 3.0

        draw_arc(
            center,
            ring_radius,
            PI,
            TAU,
            64,
            ring_color,
            1.0,
            true
        )


func draw_radar_grid(
    center: Vector2,
    radius: float
) -> void:

    # Horizontal radar boundary.
    draw_line(
        Vector2(center.x - radius, center.y),
        Vector2(center.x + radius, center.y),
        grid_color,
        1.0
    )

    # Forward centre line.
    draw_line(
        center,
        Vector2(center.x, center.y - radius),
        grid_color,
        1.0
    )

    # Left diagonal.
    var left_direction: Vector2 = Vector2(
        cos(PI * 1.25),
        sin(PI * 1.25)
    )

    draw_line(
        center,
        center + left_direction * radius,
        grid_color,
        1.0
    )

    # Right diagonal.
    var right_direction: Vector2 = Vector2(
        cos(PI * 1.75),
        sin(PI * 1.75)
    )

    draw_line(
        center,
        center + right_direction * radius,
        grid_color,
        1.0
    )


func draw_sweep(
    center: Vector2,
    radius: float
) -> void:

    var points: PackedVector2Array = PackedVector2Array()

    points.append(center)

    var segments: int = 16
    var sweep_width: float = 0.25

    var current_angle: float = PI + sweep_angle

    for i: int in range(segments + 1):
        var angle: float = current_angle - sweep_width * (
            float(i) / float(segments)
        )

        points.append(
            center + Vector2(cos(angle), sin(angle)) * radius
        )

    draw_colored_polygon(points, sweep_color)

    var end_point: Vector2 = center + Vector2(
        cos(current_angle),
        sin(current_angle)
    ) * radius

    draw_line(
        center,
        end_point,
        asteroid_color,
        1.2
    )


func draw_player(center: Vector2) -> void:
    var points: PackedVector2Array = PackedVector2Array([
        center + Vector2(0.0, -7.0),
        center + Vector2(5.0, 5.0),
        center + Vector2(0.0, 2.0),
        center + Vector2(-5.0, 5.0)
    ])

    draw_colored_polygon(points, player_color)


func draw_contacts(
    center: Vector2,
    radius: float
) -> void:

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

    # Player's forward and right directions.
    var forward: Vector2 = Vector2.UP.rotated(
        ship.global_rotation
    )

    var right: Vector2 = Vector2.RIGHT.rotated(
        ship.global_rotation
    )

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

        # Determine whether the object is in front.
        var forward_distance: float = relative_position.dot(
            forward
        )

        if forward_distance <= 0.0:
            continue

        # Convert world position into ship-relative coordinates.
        var lateral_distance: float = relative_position.dot(
            right
        )

        var marker_position: Vector2 = Vector2(
            center.x + (lateral_distance / radar_range) * radius,
            center.y - (forward_distance / radar_range) * radius
        )

        var contact_type: String = str(
            contact.get("type", "asteroid")
        )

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
