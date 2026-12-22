
extends Node2D

# GALACTIC FRONTIER - PLANETARY SYSTEM

@export_group("Planet Settings")
@export var planet_display_name: String = "FROST FRONTIER"
@export var planet_description: String = "Remote frozen planetary settlement."

@export_group("Landing Position")
@export var ship_landing_offset: Vector2 = Vector2(220.0, 0.0)

@onready var landing_pad: Node2D = $LandingPad
@onready var planetary_camera: Camera2D = $PlanetaryCamera
@onready var planetary_hud: CanvasLayer = $PlanetaryHUD

var player_ship: CharacterBody2D = null

var original_game: Node = null
var original_parent: Node = null

var original_player_index: int = 0

var original_game_process_mode: Node.ProcessMode
var original_player_process_mode: Node.ProcessMode

var original_player_transform: Transform2D
var original_player_camera: Camera2D = null

# PLAYER HUD REFERENCES
var exploration_hud: CanvasLayer = null
var ammunition_hud: CanvasLayer = null

# ORIGINAL HUD VISIBILITY
var original_exploration_visibility: bool = true
var original_ammunition_visibility: bool = true

var transition_overlay: ColorRect = null
var leaving_planet: bool = false


func _ready() -> void:
	planetary_camera.enabled = true
	planetary_camera.make_current()

	planetary_hud.visible = true


# ==================================================
# ENTER PLANET
# ==================================================

func begin_planet_visit(
	player: CharacterBody2D,
	old_game: Node,
	old_parent: Node,
	old_index: int,
	old_game_mode: Node.ProcessMode,
	old_player_mode: Node.ProcessMode,
	old_camera: Camera2D,
	overlay: ColorRect,
	old_transform: Transform2D
) -> void:

	player_ship = player
	original_game = old_game
	original_parent = old_parent

	original_player_index = old_index

	original_game_process_mode = old_game_mode
	original_player_process_mode = old_player_mode

	original_player_camera = old_camera

	# SAVE EXACT ORIGINAL SPACE TRANSFORM.
	original_player_transform = old_transform

	transition_overlay = overlay

	# ----------------------------------------------
	# HIDE SPACE HUDS
	# ----------------------------------------------

	exploration_hud = player.get_node_or_null("ExplorationHUD") as CanvasLayer
	ammunition_hud = player.get_node_or_null("AmmunitionHUD") as CanvasLayer

	if is_instance_valid(exploration_hud):
		original_exploration_visibility = exploration_hud.visible
		exploration_hud.visible = false

	if is_instance_valid(ammunition_hud):
		original_ammunition_visibility = ammunition_hud.visible
		ammunition_hud.visible = false

	# ----------------------------------------------
	# PARK ACTUAL PLAYER SHIP TO RIGHT OF H
	# ----------------------------------------------

	player.reparent(landing_pad, false)

	player.position = ship_landing_offset
	player.rotation = 0.0
	player.velocity = Vector2.ZERO

	# ----------------------------------------------
	# ACTIVATE PLANETARY CAMERA
	# ----------------------------------------------

	planetary_camera.enabled = true
	planetary_camera.make_current()

	# SHOW PLANETARY INTERFACE
	planetary_hud.visible = true

	# ----------------------------------------------
	# FADE INTO PLANET
	# ----------------------------------------------

	var fade_out: Tween = create_tween()

	fade_out.tween_property(
		transition_overlay,
		"modulate:a",
		0.0,
		1.2
	)

	await fade_out.finished

	if is_instance_valid(transition_overlay):
		transition_overlay.get_parent().queue_free()

	transition_overlay = null

	print("PLANETARY ENVIRONMENT READY")
	print("PLAYER SHIP PARKED TO THE RIGHT OF H")


# ==================================================
# LEAVE PLANET
# ==================================================

func leave_planet() -> void:
	if leaving_planet:
		return

	if not is_instance_valid(player_ship):
		push_error("Cannot leave planet: PlayerShip is missing.")
		return

	if not is_instance_valid(original_game):
		push_error("Cannot leave planet: Original Game scene is missing.")
		return

	if not is_instance_valid(original_parent):
		push_error("Cannot leave planet: Original player parent is missing.")
		return

	leaving_planet = true
	planetary_hud.visible = false

	print("DEPARTING PLANET...")

	# ----------------------------------------------
	# FADE TO BLACK
	# ----------------------------------------------

	transition_overlay = create_fade_overlay()

	var fade_in: Tween = create_tween()

	fade_in.tween_property(
		transition_overlay,
		"modulate:a",
		1.0,
		0.8
	)

	await fade_in.finished

	# ----------------------------------------------
	# DISABLE PLANETARY CAMERA
	# ----------------------------------------------

	planetary_camera.enabled = false

	# ----------------------------------------------
	# RESTORE ORIGINAL SPACE SCENE
	# ----------------------------------------------

	original_game.visible = true
	original_game.process_mode = original_game_process_mode

	# ----------------------------------------------
	# RETURN PLAYER TO ORIGINAL PARENT
	# ----------------------------------------------

	player_ship.reparent(original_parent, false)

	# RESTORE EXACT ORIGINAL SPACE TRANSFORM.
	player_ship.global_transform = original_player_transform

	# ----------------------------------------------
	# RESTORE PLANET ENTRY SYSTEM
	# ----------------------------------------------

	var planets: Array[Node] = get_tree().get_nodes_in_group("planets")

	for planet: Node in planets:
		if planet.is_inside_tree() and planet.has_method("on_player_returned"):
			planet.call("on_player_returned", player_ship)

	# ----------------------------------------------
	# RESTORE ORIGINAL SIBLING POSITION
	# ----------------------------------------------

	var safe_index: int = mini(
		original_player_index,
		original_parent.get_child_count() - 1
	)

	original_parent.move_child(player_ship, safe_index)

	# ----------------------------------------------
	# RESTORE PLAYER PROCESSING
	# ----------------------------------------------

	player_ship.process_mode = original_player_process_mode
	player_ship.velocity = Vector2.ZERO

	# ----------------------------------------------
	# RESTORE ORIGINAL PLAYER CAMERA
	# ----------------------------------------------

	if is_instance_valid(original_player_camera):
		original_player_camera.enabled = true
		original_player_camera.make_current()

	# ----------------------------------------------
	# RESTORE SPACE HUDS
	# ----------------------------------------------

	if is_instance_valid(exploration_hud):
		exploration_hud.visible = original_exploration_visibility

	if is_instance_valid(ammunition_hud):
		ammunition_hud.visible = original_ammunition_visibility

	# ----------------------------------------------
	# RETURN TO ORIGINAL SCENE
	# ----------------------------------------------

	get_tree().current_scene = original_game

	# ----------------------------------------------
	# FADE BACK INTO SPACE
	# ----------------------------------------------

	var fade_out: Tween = create_tween()

	fade_out.tween_property(
		transition_overlay,
		"modulate:a",
		0.0,
		1.2
	)

	await fade_out.finished

	print("RETURNED TO SPACE")
	print("SPACE HUDS RESTORED")

	if is_instance_valid(transition_overlay):
		transition_overlay.get_parent().queue_free()

	queue_free()


# ==================================================
# FADE OVERLAY
# ==================================================

func create_fade_overlay() -> ColorRect:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100

	get_tree().root.add_child(layer)

	var background: ColorRect = ColorRect.new()

	background.color = Color.BLACK
	background.modulate.a = 0.0
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE

	background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	layer.add_child(background)

	return background
