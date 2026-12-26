
extends CanvasLayer

# ============================================================
# GALACTIC FRONTIER - FLIGHT SYSTEM FAILURE
# Futuristic emergency shutdown and game-over interface.
# ============================================================

@export var player_path: NodePath = NodePath("..")

@export_range(0.0, 1.0) var critical_health_ratio := 0.25
@export_range(0.0, 1.0) var severe_health_ratio := 0.10

@export var critical_flicker_interval := 1.0
@export var severe_flicker_interval := 0.35

@export var shutdown_delay := 0.25
@export var fade_duration := 3.0
@export var black_screen_hold := 1.5

@export var warning_reveal_duration := 1.0
@export var button_reveal_duration := 0.65

# ------------------------------------------------------------
# EXISTING HUD
# ------------------------------------------------------------

@onready var exploration_hud: Node = $ExplorationHUD
@onready var ammunition_hud: Node = $AmmunitionHUD
@onready var inventory_hud: Node = $InventoryHUD
@onready var hull_integrity_hud: Node = $HullIntegrityHUD
@onready var galaxy_map: Node = $GalaxyMap

# ------------------------------------------------------------
# FAILURE INTERFACE
# ------------------------------------------------------------

@onready var failure_overlay: Control = $FailureOverlay
@onready var fade: ColorRect = $FailureOverlay/Fade

@onready var center_container: CenterContainer = \
	$FailureOverlay/CenterContainer

@onready var game_over_panel: PanelContainer = \
	$FailureOverlay/CenterContainer/GameOverPanel

@onready var content: VBoxContainer = \
	$FailureOverlay/CenterContainer/GameOverPanel/VBoxContainer

@onready var warning_label: Label = \
	$FailureOverlay/CenterContainer/GameOverPanel/VBoxContainer/WarningLabel

@onready var status_label: Label = \
	$FailureOverlay/CenterContainer/GameOverPanel/VBoxContainer/StatusMessage

@onready var restart_button: Button = \
	$FailureOverlay/CenterContainer/GameOverPanel/VBoxContainer/RestartButton

@onready var quit_button: Button = \
	$FailureOverlay/CenterContainer/GameOverPanel/VBoxContainer/QuitButton

# ------------------------------------------------------------
# STATE
# ------------------------------------------------------------

var player: Node

var hud_elements: Array[Node] = []
var original_visibility: Dictionary = {}

var flicker_timer := 0.0
var blackout_timer := 0.0

var flicker_active := false
var blackout_active := false
var ship_destroyed := false
var sequence_started := false


# ============================================================
# INITIALIZATION
# ============================================================

func _ready() -> void:
	randomize()

	hud_elements = [
		exploration_hud,
		ammunition_hud,
		inventory_hud,
		hull_integrity_hud,
		galaxy_map
	]

	for element in hud_elements:
		if is_instance_valid(element):
			original_visibility[element.get_instance_id()] = element.visible

	player = get_node_or_null(player_path)

	_setup_failure_interface()

	if player == null:
		push_error("HUD FAILURE: PlayerShip not found.")
		return

	if player.has_signal("health_changed"):
		player.health_changed.connect(_on_health_changed)

	if player.has_signal("ship_destroyed"):
		player.ship_destroyed.connect(_on_ship_destroyed)

	var hp = player.get("current_health")
	var max_hp = player.get("maximum_health")

	if hp != null and max_hp != null:
		_on_health_changed(float(hp), float(max_hp))


# ============================================================
# INTERFACE SETUP
# ============================================================

func _setup_failure_interface() -> void:
	failure_overlay.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	failure_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	fade.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	fade.color = Color.BLACK
	fade.modulate.a = 0.0
	fade.visible = false
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE

	center_container.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	center_container.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Panel dimensions and spacing.
	game_over_panel.custom_minimum_size = Vector2(560, 400)
	game_over_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	game_over_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	content.add_theme_constant_override("separation", 22)
	content.alignment = BoxContainer.ALIGNMENT_CENTER

	# Warning.
	warning_label.text = "VESSEL LOST"
	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_label.add_theme_font_size_override("font_size", 34)
	warning_label.add_theme_color_override(
		"font_color",
		Color("#FF4655")
	)

	# Status.
	status_label.text = \
        "SHIP IS OUT OF CONTROLL\nALL PRIMARY FLIGHT SYSTEMS OFFLINE"

	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 14)
	status_label.add_theme_color_override(
		"font_color",
		Color("#91A5B6")
	)

	# Buttons.
	restart_button.text = "RESTART MISSION"
	quit_button.text = "ABANDON MISSION"

	restart_button.custom_minimum_size = Vector2(400, 58)
	quit_button.custom_minimum_size = Vector2(400, 58)

	restart_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	_style_button(
		restart_button,
		Color("#54DFFF"),
		Color("#102B38"),
		Color("#173D4D")
	)

	_style_button(
		quit_button,
		Color("#FF6570"),
		Color("#29151B"),
		Color("#3A1B23")
	)

	restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	# Hide the entire interface until the sequence finishes.
	game_over_panel.visible = false

	warning_label.modulate.a = 0.0
	status_label.modulate.a = 0.0

	restart_button.modulate.a = 0.0
	quit_button.modulate.a = 0.0

	restart_button.disabled = true
	quit_button.disabled = true


# ============================================================
# CUSTOM BUTTON STYLE
# ============================================================

func _style_button(
	button: Button,
	accent: Color,
	normal_color: Color,
	hover_color: Color
) -> void:

	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", accent)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", accent)
	button.add_theme_color_override("font_disabled_color", Color("#536779"))

	var normal := StyleBoxFlat.new()
	normal.bg_color = normal_color
	normal.border_color = accent
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(3)
	normal.content_margin_left = 24
	normal.content_margin_right = 24
	normal.content_margin_top = 15
	normal.content_margin_bottom = 15

	var hover := StyleBoxFlat.new()
	hover.bg_color = hover_color
	hover.border_color = Color.WHITE
	hover.set_border_width_all(2)
	hover.set_corner_radius_all(3)
	hover.content_margin_left = 24
	hover.content_margin_right = 24
	hover.content_margin_top = 15
	hover.content_margin_bottom = 15

	var pressed := StyleBoxFlat.new()
	pressed.bg_color = accent.darkened(0.65)
	pressed.border_color = accent
	pressed.set_border_width_all(2)
	pressed.set_corner_radius_all(3)

	var disabled := normal.duplicate()
	disabled.bg_color = Color("#090E14")
	disabled.border_color = Color("#34434E")

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", hover)


# ============================================================
# DAMAGE AND HUD FAILURE
# ============================================================

func _process(delta: float) -> void:
	if ship_destroyed or not flicker_active:
		return

	if blackout_active:
		blackout_timer -= delta

		if blackout_timer <= 0.0:
			blackout_active = false
			_restore_hud()

		return

	flicker_timer -= delta

	if flicker_timer <= 0.0:
		_perform_flicker()


func _on_health_changed(
	current_health: float,
	maximum_health: float
) -> void:

	if ship_destroyed or maximum_health <= 0.0:
		return

	var ratio := current_health / maximum_health

	if ratio <= critical_health_ratio:
		flicker_active = true
	else:
		flicker_active = false
		blackout_active = false
		_restore_hud()


func _perform_flicker() -> void:
	if ship_destroyed or not is_instance_valid(player):
		return

	var hp := float(player.get("current_health"))
	var max_hp := float(player.get("maximum_health"))

	if max_hp <= 0.0:
		return

	var ratio := hp / max_hp

	var interval := critical_flicker_interval

	if ratio <= severe_health_ratio:
		interval = severe_flicker_interval

	flicker_timer = interval * randf_range(0.65, 1.4)

	# Full blackout at severe damage.
	if ratio <= severe_health_ratio and randf() < 0.30:
		_start_blackout()
		return

	var shuffled := hud_elements.duplicate()
	shuffled.shuffle()

	var count := 1

	if ratio <= severe_health_ratio:
		count = randi_range(2, 3)

	for i in range(min(count, shuffled.size())):
		var element: Node = shuffled[i]

		if is_instance_valid(element):
			element.visible = false

	blackout_timer = randf_range(0.08, 0.20)
	blackout_active = true


func _start_blackout() -> void:
	_set_all_hud_visible(false)

	blackout_timer = randf_range(0.2, 0.5)
	blackout_active = true


func _set_all_hud_visible(state: bool) -> void:
	for element in hud_elements:
		if is_instance_valid(element):
			element.visible = state


func _restore_hud() -> void:
	for element in hud_elements:
		if not is_instance_valid(element):
			continue

		var id := element.get_instance_id()

		if original_visibility.has(id):
			element.visible = original_visibility[id]


# ============================================================
# DESTRUCTION SEQUENCE
# ============================================================

func _on_ship_destroyed() -> void:
	if ship_destroyed:
		return

	ship_destroyed = true
	flicker_active = false
	blackout_active = false

	if sequence_started:
		return

	sequence_started = true

	_run_destruction_sequence()


func _run_destruction_sequence() -> void:
	# 1. Progressive system shutdown.
	var shutdown_order := [
		exploration_hud,
		galaxy_map,
		ammunition_hud,
		inventory_hud,
		hull_integrity_hud
	]

	for element in shutdown_order:
		if not is_instance_valid(element):
			continue

		element.visible = false

		await get_tree().create_timer(
			shutdown_delay
		).timeout

	# 2. Complete screen fade.
	fade.visible = true
	fade.modulate.a = 0.0

	var fade_tween := create_tween()
	fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	fade_tween.tween_property(
		fade,
		"modulate:a",
		1.0,
		fade_duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	await fade_tween.finished

	# 3. Hold complete darkness.
	await get_tree().create_timer(
		black_screen_hold
	).timeout

	# 4. Reveal emergency interface.
	_show_emergency_interface()


# ============================================================
# CINEMATIC GAME OVER REVEAL
# ============================================================

func _show_emergency_interface() -> void:
	failure_overlay.mouse_filter = Control.MOUSE_FILTER_STOP

	game_over_panel.visible = true

	# The panel itself starts invisible and fades in.
	game_over_panel.modulate.a = 0.0

	var panel_tween := create_tween()
	panel_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	panel_tween.tween_property(
		game_over_panel,
		"modulate:a",
		1.0,
		0.8
	)

	await panel_tween.finished

	# Warning appears first.
	var warning_tween := create_tween()
	warning_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	warning_tween.tween_property(
		warning_label,
		"modulate:a",
		1.0,
		warning_reveal_duration
	)

	await warning_tween.finished

	# Status information follows.
	var status_tween := create_tween()
	status_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	status_tween.tween_property(
		status_label,
		"modulate:a",
		1.0,
		0.8
	)

	await status_tween.finished

	# Restart appears first.
	await get_tree().create_timer(0.4).timeout

	restart_button.disabled = false

	var restart_tween := create_tween()
	restart_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	restart_tween.tween_property(
		restart_button,
		"modulate:a",
		1.0,
		button_reveal_duration
	)

	await restart_tween.finished

	# Quit appears last.
	await get_tree().create_timer(0.3).timeout

	quit_button.disabled = false

	var quit_tween := create_tween()
	quit_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	quit_tween.tween_property(
		quit_button,
		"modulate:a",
		1.0,
		button_reveal_duration
	)

	await quit_tween.finished

	restart_button.grab_focus()


# ============================================================
# BUTTON ACTIONS
# ============================================================

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()
