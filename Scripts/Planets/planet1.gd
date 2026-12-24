
extends Node2D

# GALACTIC FRONTIER - ADVANCED PLANET ENTRY & EXPLORATION

@export_group("Planet Identity")
@export var planet_id: String = "planet_01"
@export var planet_name: String = "Unknown Planet"
@export var planet_class: String = "Terrestrial"

@export_group("Fixed Galaxy Location")
@export var galaxy_position: Vector2 = Vector2.ZERO

@export_group("Arrival")
@export var entry_radius: float = 2500.0
@export var auto_entry_radius: float = 900.0
@export var minimum_approach_speed: float = 40.0
@export var approach_dot_threshold: float = 0.2

@export_group("Destination")
@export var destination_scene: PackedScene

@onready var entry_zone: Area2D = $EntryZone
@onready var collision_shape: CollisionShape2D = $EntryZone/CollisionShape2D
@onready var auto_entry_zone: Area2D = $AutoEntryZone
@onready var auto_collision_shape: CollisionShape2D = $AutoEntryZone/CollisionShape2D
@onready var departure_point: Marker2D = $DeparturePoint

var nearby_player: CharacterBody2D = null
var auto_entry_player: CharacterBody2D = null

var entering_planet: bool = false
var reentry_locked: bool = false

var prompt_layer: CanvasLayer
var prompt_panel: PanelContainer


func _ready() -> void:
	add_to_group("planets")

	var outer_circle: CircleShape2D = CircleShape2D.new()
	outer_circle.radius = entry_radius
	collision_shape.shape = outer_circle

	var inner_circle: CircleShape2D = CircleShape2D.new()
	inner_circle.radius = auto_entry_radius
	auto_collision_shape.shape = inner_circle

	entry_zone.monitoring = true
	auto_entry_zone.monitoring = true

	entry_zone.body_entered.connect(_on_body_entered)
	entry_zone.body_exited.connect(_on_body_exited)

	auto_entry_zone.body_entered.connect(_on_auto_entry_body_entered)
	auto_entry_zone.body_exited.connect(_on_auto_entry_body_exited)

	create_entry_ui()

	print("PLANET INITIALIZED: ", planet_name)
	print("FIXED GALAXY POSITION: ", galaxy_position)


func _physics_process(_delta: float) -> void:
	if entering_planet or reentry_locked:
		return

	if not is_instance_valid(auto_entry_player):
		return

	if is_ship_approaching(auto_entry_player):
		nearby_player = auto_entry_player
		print("AUTOMATIC PLANET ENTRY: ", planet_name)
		enter_planet()


func is_ship_approaching(player: CharacterBody2D) -> bool:
	if not is_instance_valid(player):
		return false

	var direction_to_planet: Vector2 = global_position - player.global_position
	var distance: float = direction_to_planet.length()

	if distance > auto_entry_radius:
		return false

	var speed: float = player.velocity.length()

	if speed < minimum_approach_speed:
		return false

	var approach_direction: Vector2 = direction_to_planet.normalized()
	var movement_direction: Vector2 = player.velocity.normalized()

	var approach_dot: float = movement_direction.dot(approach_direction)

	return approach_dot > approach_dot_threshold


# ENTRY INTERFACE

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


# OUTER ZONE

func _on_body_entered(body: Node2D) -> void:
	if entering_planet:
		return

	if not body.is_in_group("player"):
		return

	if not body is CharacterBody2D:
		return

	nearby_player = body as CharacterBody2D

	# Register the planet the first time it is encountered.
	ExplorationDatabase.discover_planet(
		planet_id,
		planet_name,
		planet_class,
		galaxy_position
	)

	prompt_panel.visible = not reentry_locked

	print("PLANET APPROACH DETECTED: ", planet_name)


func _on_body_exited(body: Node2D) -> void:
	if body != nearby_player or entering_planet:
		return

	nearby_player = null
	prompt_panel.visible = false

	reentry_locked = false

	print("PLANET APPROACH ZONE CLEARED: ", planet_name)


# INNER AUTOMATIC ENTRY ZONE

func _on_auto_entry_body_entered(body: Node2D) -> void:
	if entering_planet or reentry_locked:
		return

	if not body.is_in_group("player"):
		return

	if not body is CharacterBody2D:
		return

	auto_entry_player = body as CharacterBody2D

	print("AUTOMATIC ENTRY ZONE REACHED: ", planet_name)


func _on_auto_entry_body_exited(body: Node2D) -> void:
	if body == auto_entry_player:
		auto_entry_player = null


# MANUAL ENTRY

func _unhandled_input(event: InputEvent) -> void:
	if entering_planet or reentry_locked:
		return

	if not is_instance_valid(nearby_player):
		return

	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey

		if key.pressed and not key.echo and key.keycode == KEY_E:
			get_viewport().set_input_as_handled()
			enter_planet()


# PLANET TRANSITION

func enter_planet() -> void:
	if entering_planet or reentry_locked:
		return

	if destination_scene == null:
		push_error("No destination scene assigned to " + planet_name)
		return

	if not is_instance_valid(nearby_player):
		return

	entering_planet = true
	prompt_panel.visible = false

	var player: CharacterBody2D = nearby_player
	nearby_player = null
	auto_entry_player = null

	var old_scene: Node = get_tree().current_scene
	var old_parent: Node = player.get_parent()
	var old_index: int = player.get_index()

	var old_game_process_mode: Node.ProcessMode = old_scene.process_mode
	var old_player_process_mode: Node.ProcessMode = player.process_mode

	var player_camera: Camera2D = player.get_node_or_null(
		"Camera2D"
	) as Camera2D

	var old_player_transform: Transform2D = player.global_transform
	var saved_departure_transform: Transform2D = departure_point.global_transform

	var overlay: ColorRect = create_fade_overlay()

	print("ENTERING PLANET: ", planet_name)

	var fade_in: Tween = create_tween()
	fade_in.tween_property(overlay, "modulate:a", 1.0, 0.8)
	await fade_in.finished

	var instance: Node = destination_scene.instantiate()

	if not instance is Node2D:
		push_error("Planet destination root must be Node2D.")
		instance.free()
		overlay.get_parent().queue_free()
		entering_planet = false
		return

	var destination: Node2D = instance as Node2D
	get_tree().root.add_child(destination)

	var landing_pad: Node = destination.get_node_or_null("LandingPad")

	if landing_pad == null:
		push_error("PlanetarySystem is missing LandingPad.")
		destination.queue_free()
		overlay.get_parent().queue_free()
		entering_planet = false
		return

	player.reparent(landing_pad, false)
	player.position = Vector2.ZERO
	player.rotation = 0.0
	player.velocity = Vector2.ZERO

	if player_camera != null:
		player_camera.enabled = false

	player.process_mode = Node.PROCESS_MODE_DISABLED

	old_scene.visible = false
	old_scene.process_mode = Node.PROCESS_MODE_DISABLED

	get_tree().current_scene = destination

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
		old_player_transform,
		saved_departure_transform
	)

	print("PLANET LOADED: ", planet_name)


# FADE OVERLAY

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


# RESTORE PLANET ENTRY AFTER DEPARTURE

func on_player_returned(player: CharacterBody2D) -> void:
	entering_planet = false
	nearby_player = player
	auto_entry_player = null

	reentry_locked = true

	if is_instance_valid(prompt_panel):
		prompt_panel.visible = false

	print("PLANET ENTRY RESTORED: ", planet_name)
	print("RE-ENTRY LOCK ACTIVE")
