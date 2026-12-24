
extends Control

# GALACTIC FRONTIER - GALAXY MAP

var map_open: bool = false
var zoom: float = 0.035
var map_center: Vector2 = Vector2.ZERO
var waypoint: Vector2 = Vector2.ZERO
var has_waypoint: bool = false

var player: Node2D = null


func _ready() -> void:
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		var players: Array[Node] = get_tree().get_nodes_in_group("player")

		if not players.is_empty():
			player = players[0] as Node2D

	if map_open:
		queue_redraw()


func _draw() -> void:
	if not map_open:
		return

	var screen_center: Vector2 = size / 2.0

	draw_rect(
		Rect2(Vector2.ZERO, size),
		Color(0.008, 0.015, 0.028, 0.97)
	)

	# DISCOVERED PLANETS

	var planets: Array[Dictionary] = ExplorationDatabase.get_discovered_planets()

	for planet: Dictionary in planets:
		var galaxy_pos: Vector2 = Vector2(
			float(planet.get("x", 0.0)),
			float(planet.get("y", 0.0))
		)

		var map_pos: Vector2 = screen_center + (galaxy_pos - map_center) * zoom

		if Rect2(Vector2.ZERO, size).has_point(map_pos):
			draw_circle(map_pos, 5.0, Color(0.1, 0.85, 1.0))

			draw_string(
				ThemeDB.fallback_font,
				map_pos + Vector2(12.0, 4.0),
				str(planet.get("name", "UNKNOWN")),
				HORIZONTAL_ALIGNMENT_LEFT,
				-1.0,
				13,
				Color(0.7, 0.9, 1.0)
			)

	# PLAYER POSITION

	if is_instance_valid(player):
		var player_pos: Vector2 = screen_center + (
			player.global_position - map_center
		) * zoom

		draw_circle(player_pos, 6.0, Color(0.3, 1.0, 0.65))

	# WAYPOINT

	if has_waypoint:
		var waypoint_pos: Vector2 = screen_center + (
			waypoint - map_center
		) * zoom

		draw_circle(waypoint_pos, 7.0, Color(1.0, 0.65, 0.15))
		draw_arc(
			waypoint_pos,
			13.0,
			0.0,
			TAU,
			32,
			Color(1.0, 0.65, 0.15),
			2.0
		)


func open_map() -> void:
	map_open = true
	visible = true

	if is_instance_valid(player):
		map_center = player.global_position

	queue_redraw()


func close_map() -> void:
	map_open = false
	visible = false


func _gui_input(event: InputEvent) -> void:
	if not map_open:
		return

	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton

		if mouse_event.pressed:
			if mouse_event.button_index == MOUSE_BUTTON_LEFT:
				var screen_center: Vector2 = size / 2.0

				waypoint = map_center + (
					mouse_event.position - screen_center
				) / zoom

				has_waypoint = true
				queue_redraw()
				accept_event()

			elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom = minf(zoom * 1.2, 0.2)
				queue_redraw()
				accept_event()

			elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom = maxf(zoom / 1.2, 0.005)
				queue_redraw()
				accept_event()
