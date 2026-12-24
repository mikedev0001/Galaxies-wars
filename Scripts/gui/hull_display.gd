
extends Control

# GALACTIC FRONTIER - HULL INTEGRITY DISPLAY

@export_group("Display")
@export var panel_position: Vector2 = Vector2(18.0, 18.0)
@export var panel_size: Vector2 = Vector2(280.0, 82.0)

@export_group("Colors")
@export var background_color: Color = Color(0.025, 0.045, 0.065, 0.92)
@export var border_color: Color = Color(0.15, 0.35, 0.43, 0.9)
@export var healthy_color: Color = Color(0.1, 0.85, 0.95)
@export var warning_color: Color = Color(1.0, 0.65, 0.12)
@export var critical_color: Color = Color(1.0, 0.18, 0.16)
@export var text_color: Color = Color(0.75, 0.86, 0.91)

var player: CharacterBody2D = null

var current_health: float = 100.0
var maximum_health: float = 100.0

var damage_flash: float = 0.0
var critical_flash: float = 0.0

var current_bar_color: Color = Color(0.1, 0.85, 0.95)


func _ready() -> void:
    custom_minimum_size = panel_size
    size = panel_size
    position = panel_position

    mouse_filter = Control.MOUSE_FILTER_IGNORE

    resolve_player()


func _process(delta: float) -> void:
    if damage_flash > 0.0:
        damage_flash = maxf(damage_flash - delta * 2.5, 0.0)

    if critical_flash > 0.0:
        critical_flash = maxf(critical_flash - delta * 2.0, 0.0)

    if damage_flash > 0.0 or critical_flash > 0.0:
        queue_redraw()


func resolve_player() -> void:
    var players: Array[Node] = get_tree().get_nodes_in_group("player")

    if players.is_empty():
        push_warning("Hull HUD: PlayerShip was not found.")
        return

    player = players[0] as CharacterBody2D

    if player == null:
        return

    if player.has_signal("health_changed"):
        player.health_changed.connect(_on_health_changed)

    if player.has_signal("ship_destroyed"):
        player.ship_destroyed.connect(_on_ship_destroyed)

    if "current_health" in player:
        current_health = player.current_health

    if "maximum_health" in player:
        maximum_health = player.maximum_health

    update_health_color()
    queue_redraw()


func _on_health_changed(new_health: float, max_health: float) -> void:
    var previous_health: float = current_health

    current_health = new_health
    maximum_health = max_health

    if current_health < previous_health:
        damage_flash = 1.0

    if get_health_percentage() <= 25.0:
        critical_flash = 1.0

    update_health_color()
    queue_redraw()


func _on_ship_destroyed() -> void:
    current_health = 0.0
    critical_flash = 1.0
    update_health_color()
    queue_redraw()


func get_health_percentage() -> float:
    if maximum_health <= 0.0:
        return 0.0

    return clampf(
        current_health / maximum_health * 100.0,
        0.0,
        100.0
    )


func update_health_color() -> void:
    var percentage: float = get_health_percentage()

    if percentage <= 25.0:
        current_bar_color = critical_color
    elif percentage <= 50.0:
        current_bar_color = warning_color
    else:
        current_bar_color = healthy_color


func _draw() -> void:
    var font: Font = ThemeDB.fallback_font

    var text_width: float = panel_size.x - 24.0

    # MAIN PANEL

    draw_rect(
        Rect2(Vector2.ZERO, panel_size),
        background_color,
        true
    )

    draw_rect(
        Rect2(Vector2.ZERO, panel_size),
        border_color,
        false,
        1.0
    )

    # CORNER DETAILS

    var corner_size: float = 9.0

    draw_line(Vector2(0, 0), Vector2(corner_size, 0), healthy_color, 2.0)
    draw_line(Vector2(0, 0), Vector2(0, corner_size), healthy_color, 2.0)

    draw_line(
        Vector2(panel_size.x, 0),
        Vector2(panel_size.x - corner_size, 0),
        healthy_color,
        2.0
    )

    # HEADER

    draw_string(
        font,
        Vector2(12, 20),
        "HULL INTEGRITY",
        HORIZONTAL_ALIGNMENT_LEFT,
        text_width,
        11,
        text_color
    )

    var percentage: float = get_health_percentage()

    var status_text: String = "NOMINAL"

    if percentage <= 0.0:
        status_text = "DESTROYED"
    elif percentage <= 25.0:
        status_text = "CRITICAL"
    elif percentage <= 50.0:
        status_text = "DAMAGED"

    draw_string(
        font,
        Vector2(12, 20),
        status_text,
        HORIZONTAL_ALIGNMENT_RIGHT,
        text_width,
        10,
        current_bar_color
    )

    # HEALTH BAR

    var bar_position: Vector2 = Vector2(12, 33)
    var bar_size: Vector2 = Vector2(panel_size.x - 24.0, 14.0)

    draw_rect(
        Rect2(bar_position, bar_size),
        Color(0.07, 0.10, 0.13, 1.0),
        true
    )

    var fill_width: float = bar_size.x * percentage / 100.0

    var fill_color: Color = current_bar_color

    if damage_flash > 0.0:
        fill_color = fill_color.lerp(
            Color.WHITE,
            damage_flash * 0.35
        )

    if fill_width > 0.0:
        draw_rect(
            Rect2(
                bar_position,
                Vector2(fill_width, bar_size.y)
            ),
            fill_color,
            true
        )

    # BAR SEGMENTS

    for i in range(1, 10):
        var segment_x: float = (
            bar_position.x + bar_size.x * float(i) / 10.0
        )

        draw_line(
            Vector2(segment_x, bar_position.y),
            Vector2(segment_x, bar_position.y + bar_size.y),
            Color(0.01, 0.025, 0.035, 0.8),
            1.0
        )

    # BOTTOM INFORMATION

    var health_text: String = "%03d / %03d HP" % [
        int(round(current_health)),
        int(round(maximum_health))
    ]

    draw_string(
        font,
        Vector2(12, 68),
        health_text,
        HORIZONTAL_ALIGNMENT_LEFT,
        text_width,
        11,
        text_color
    )

    draw_string(
        font,
        Vector2(12, 68),
        "SYS // H-01",
        HORIZONTAL_ALIGNMENT_RIGHT,
        text_width,
        9,
        border_color
    )
