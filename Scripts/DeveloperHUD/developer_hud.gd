
extends CanvasLayer

# GALACTIC FRONTIER - DEVELOPER TELEMETRY

@export var ship_path: NodePath = NodePath()
@export var camera_path: NodePath = NodePath()
@export var update_interval: float = 0.15

@onready var title_label: Label = $Panel/Margin/Content/Title
@onready var performance_info: Label = $Panel/Margin/Content/PerformanceInfo
@onready var ship_info: Label = $Panel/Margin/Content/ShipInfo
@onready var world_info: Label = $Panel/Margin/Content/WorldInfo

var update_accumulator: float = 0.0
var maximum_recorded_speed: float = 0.0

var ship_node: CharacterBody2D = null
var camera_node: Camera2D = null

var ship_reference_resolved: bool = false
var camera_reference_resolved: bool = false


func _ready() -> void:
	update_interval = maxf(update_interval, 0.01)

	# Hidden when the game starts.
	visible = false

	_resolve_references()
	_update_telemetry()


func _process(delta: float) -> void:
	if not visible:
		return

	update_accumulator += delta

	if update_accumulator < update_interval:
		return

	update_accumulator = 0.0
	_update_telemetry()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return

	var key_event: InputEventKey = event as InputEventKey

	if key_event.pressed and not key_event.echo:
		if key_event.physical_keycode == KEY_F3:
			visible = not visible
			get_viewport().set_input_as_handled()

			if visible:
				_update_telemetry()


func _resolve_references() -> void:
	if not ship_reference_resolved:
		ship_node = null

		if not ship_path.is_empty():
			var resolved_ship: Node = get_node_or_null(ship_path)

			if resolved_ship is CharacterBody2D:
				ship_node = resolved_ship as CharacterBody2D

		ship_reference_resolved = true

	if not camera_reference_resolved:
		camera_node = null

		if not camera_path.is_empty():
			var resolved_camera: Node = get_node_or_null(camera_path)

			if resolved_camera is Camera2D:
				camera_node = resolved_camera as Camera2D

		# Fallback to the player's camera.
		if camera_node == null:
			var player: Node = get_tree().get_first_node_in_group("player")

			if player != null:
				camera_node = player.get_node_or_null("Camera2D") as Camera2D

		camera_reference_resolved = true


func _update_telemetry() -> void:
	if not visible:
		return

	_update_performance()
	_update_ship()
	_update_world()


func _update_performance() -> void:
	var fps: float = Performance.get_monitor(Performance.TIME_FPS)
	var frame_time: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var memory_bytes: float = Performance.get_monitor(Performance.MEMORY_STATIC)
	var memory_mb: float = memory_bytes / 1048576.0
	var object_count: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

	performance_info.text = (
		"FPS:             %.0f\n"
		+ "FRAME TIME:      %.2f ms\n"
		+ "MEMORY:          %.1f MB\n"
		+ "OBJECTS:         %d\n"
		+ "DRAW CALLS:      %d"
	) % [fps, frame_time, memory_mb, object_count, draw_calls]


func _update_ship() -> void:
	if ship_node == null:
		ship_info.text = "SHIP NOT FOUND"
		return

	var ship_velocity: Vector2 = ship_node.velocity
	var current_speed: float = ship_velocity.length()

	maximum_recorded_speed = maxf(maximum_recorded_speed, current_speed)

	var ship_position: Vector2 = ship_node.global_position

	ship_info.text = (
		"SPEED:           %.1f\n"
		+ "MAX SPEED:       %.1f\n"
		+ "VELOCITY X:      %.1f\n"
		+ "VELOCITY Y:      %.1f\n"
		+ "POSITION X:      %.1f\n"
		+ "POSITION Y:      %.1f"
	) % [
		current_speed,
		maximum_recorded_speed,
		ship_velocity.x,
		ship_velocity.y,
		ship_position.x,
		ship_position.y
	]


func _update_world() -> void:
	if camera_node == null:
		world_info.text = "CAMERA NOT FOUND"
		return

	var camera_zoom: Vector2 = camera_node.zoom
	var camera_position: Vector2 = camera_node.global_position

	world_info.text = (
		"CAMERA ZOOM:     %.2f / %.2f\n"
		+ "CAMERA X:        %.1f\n"
		+ "CAMERA Y:        %.1f"
	) % [
		camera_zoom.x,
		camera_zoom.y,
		camera_position.x,
		camera_position.y
	]
