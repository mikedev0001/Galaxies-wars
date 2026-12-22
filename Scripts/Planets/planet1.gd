
extends Node2D

# GALACTIC FRONTIER - PLANET ENTRY

@export_group("Planet Identity")
@export var planet_name: String = "Unknown Planet"
@export var planet_class: String = "Terrestrial"

@export_group("Arrival")
@export var entry_radius: float = 2500.0

@export_group("Destination")
@export var destination_scene: PackedScene

@onready var entry_zone: Area2D = $EntryZone
@onready var collision_shape: CollisionShape2D = $EntryZone/CollisionShape2D

var nearby_player: CharacterBody2D = null
var entering_planet: bool = false

var prompt_layer: CanvasLayer
var prompt_panel: PanelContainer


func _ready() -> void:
    add_to_group("planets")

    var circle: CircleShape2D = CircleShape2D.new()
    circle.radius = entry_radius
    collision_shape.shape = circle

    entry_zone.body_entered.connect(_on_body_entered)
    entry_zone.body_exited.connect(_on_body_exited)

    create_entry_ui()

    print("PLANET INITIALIZED: ", planet_name)


func create_entry_ui() -> void:
    prompt_layer = CanvasLayer.new()
    prompt_layer.layer = 20
    add_child(prompt_layer)

    prompt_panel = PanelContainer.new()
    prompt_layer.add_child(prompt_panel)

    prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    prompt_panel.offset_left = -190.0
    prompt_panel.offset_top = -105.0
    prompt_panel.offset_right = 190.0
    prompt_panel.offset_bottom = -45.0

    var style: StyleBoxFlat = StyleBoxFlat.new()
    style.bg_color = Color(0.015, 0.025, 0.045, 0.94)
    style.border_color = Color(0.1, 0.75, 1.0, 0.9)
    style.set_border_width_all(1)
    style.set_corner_radius_all(5)

    style.content_margin_left = 15.0
    style.content_margin_right = 15.0
    style.content_margin_top = 10.0
    style.content_margin_bottom = 10.0

    prompt_panel.add_theme_stylebox_override("panel", style)

    var label: Label = Label.new()
    label.text = "PRESS [ E ] TO ENTER " + planet_name.to_upper()
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_color_override(
        "font_color",
        Color(0.55, 0.9, 1.0)
    )
    label.add_theme_font_size_override("font_size", 16)

    prompt_panel.add_child(label)
    prompt_panel.visible = false


func _on_body_entered(body: Node2D) -> void:
    if entering_planet:
        return

    if not body.is_in_group("player"):
        return

    if not body is CharacterBody2D:
        return

    nearby_player = body as CharacterBody2D
    prompt_panel.visible = true

    print("PLANET APPROACH DETECTED: ", planet_name)


func _on_body_exited(body: Node2D) -> void:
    if body != nearby_player or entering_planet:
        return

    nearby_player = null
    prompt_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
    if entering_planet or nearby_player == null:
        return

    if event is InputEventKey:
        var key: InputEventKey = event as InputEventKey

        if key.pressed and not key.echo and key.keycode == KEY_E:
            get_viewport().set_input_as_handled()
            enter_planet()


func enter_planet() -> void:
    if destination_scene == null:
        push_error("No destination scene assigned to " + planet_name)
        return

    if not is_instance_valid(nearby_player):
        return

    entering_planet = true
    prompt_panel.visible = false

    var player: CharacterBody2D = nearby_player
    nearby_player = null

    var old_scene: Node = get_tree().current_scene
    var old_parent: Node = player.get_parent()
    var old_index: int = player.get_index()

    var old_game_process_mode: Node.ProcessMode = old_scene.process_mode
    var old_player_process_mode: Node.ProcessMode = player.process_mode

    var player_camera: Camera2D = player.get_node_or_null(
        "Camera2D"
    ) as Camera2D

    # SAVE THE EXACT ORIGINAL SPACE TRANSFORM BEFORE MOVING THE SHIP.
    var old_player_transform: Transform2D = player.global_transform

    var overlay: ColorRect = create_fade_overlay()

    print("ENTERING PLANET: ", planet_name)

    # Fade to black.
    var fade_in: Tween = create_tween()
    fade_in.tween_property(overlay, "modulate:a", 1.0, 0.8)
    await fade_in.finished

    # Load destination scene.
    var instance: Node = destination_scene.instantiate()

    if not instance is Node2D:
        push_error("Planet destination root must be Node2D.")
        instance.free()
        overlay.get_parent().queue_free()
        return

    var destination: Node2D = instance as Node2D
    get_tree().root.add_child(destination)

    # Find landing pad.
    var landing_pad: Node = destination.get_node_or_null("LandingPad")

    if landing_pad == null:
        push_error("PlanetarySystem is missing LandingPad.")
        destination.queue_free()
        overlay.get_parent().queue_free()
        return

    # Transfer the actual player ship.
    player.reparent(landing_pad, false)
    player.position = Vector2.ZERO
    player.rotation = 0.0
    player.velocity = Vector2.ZERO

    # Disable the player's camera.
    if player_camera != null:
        player_camera.enabled = false

    # Disable player controls.
    player.process_mode = Node.PROCESS_MODE_DISABLED

    # Hide and pause the original space scene.
    old_scene.visible = false
    old_scene.process_mode = Node.PROCESS_MODE_DISABLED

    get_tree().current_scene = destination

    # Pass saved information to the planetary system.
    destination.call(
        "begin_planet_visit",
        player,
        old_scene,
        old_parent,
        old_index,
        old_game_process_mode,
        old_player_process_mode,
        player_camera,
        overlay,
        old_player_transform
    )

    print("PLANET LOADED: ", planet_name)


func create_fade_overlay() -> ColorRect:
    var layer: CanvasLayer = CanvasLayer.new()
    layer.layer = 100
    get_tree().root.add_child(layer)

    var background: ColorRect = ColorRect.new()
    background.color = Color.BLACK
    background.modulate.a = 0.0
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    layer.add_child(background)

    return background


func on_player_returned(player: CharacterBody2D) -> void:
    entering_planet = false
    nearby_player = player

    if is_instance_valid(prompt_panel):
        prompt_panel.visible = true

    print("PLANET ENTRY RESTORED: ", planet_name)