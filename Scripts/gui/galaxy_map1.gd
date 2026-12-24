
extends Control

# ============================================================
# GALACTIC FRONTIER
# ADVANCED HOLOGRAPHIC NAVIGATION CONSOLE
# Godot 4.8
# ============================================================


# -------------------- RESPONSIVE UI -------------------------

const DESIGN_SIZE: Vector2 = Vector2(1152.0, 648.0)

var ui_scale: float = 1.0
var ui_offset: Vector2 = Vector2.ZERO


# -------------------- PALETTE -------------------------------

const BG: Color = Color("#070C14")
const BG_HIGHLIGHT: Color = Color("#0B1420")

const SHELL: Color = Color("#182536")
const SHELL_DARK: Color = Color("#101A28")
const PANEL: Color = Color("#111D2B")
const PANEL_INNER: Color = Color("#0B1521")
const PANEL_RAISED: Color = Color("#1B2A3B")

const MAP_GLASS: Color = Color("#071421")
const MAP_GLASS_LIGHT: Color = Color("#0B1B2A")

const EDGE_LIGHT: Color = Color("#40576A")
const EDGE_DARK: Color = Color("#050A11")
const SEPARATOR: Color = Color("#263A4D")

const CYAN: Color = Color("#52D9F5")
const CYAN_DIM: Color = Color("#24748D")
const CYAN_GLOW: Color = Color("#16465A")

const AMBER: Color = Color("#F2B85F")
const ORANGE: Color = Color("#E88442")

const WHITE: Color = Color("#E4EDF5")
const MUTED: Color = Color("#8499AC")
const MUTED_DARK: Color = Color("#526679")

const GREEN: Color = Color("#71D6A5")
const RED: Color = Color("#E56D68")

const SHADOW: Color = Color("#02050A")


# -------------------- DIMENSIONS ----------------------------

const SIDE_MARGIN: float = 18.0
const TOP_HEIGHT: float = 68.0
const BOTTOM_HEIGHT: float = 43.0

const LEFT_WIDTH: float = 205.0
const RIGHT_WIDTH: float = 250.0

const PANEL_GAP: float = 13.0


# -------------------- MAP STATE -----------------------------

var map_open: bool = false

var zoom: float = 0.035
var minimum_zoom: float = 0.002
var maximum_zoom: float = 0.25

var map_center: Vector2 = Vector2.ZERO

var player: Node2D = null
var database: Node = null

var discovered_planets: Array = []
var waypoints: Array = []

var selected_planet: Dictionary = {}
var selected_waypoint: Dictionary = {}

var dragging: bool = false
var last_mouse_position: Vector2 = Vector2.ZERO


# -------------------- WAYPOINT DIALOG -----------------------

var waypoint_dialog: PanelContainer
var waypoint_name_input: LineEdit
var pending_waypoint_position: Vector2 = Vector2.ZERO


# ============================================================
# INITIALIZATION
# ============================================================

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL

	visible = false

	database = get_node_or_null("/root/ExplorationDatabase")

	find_player()
	create_waypoint_dialog()
	connect_database_signals()

	update_ui_transform()


func find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")

	for candidate: Node in players:
		if candidate is Node2D:
			player = candidate as Node2D
			return


func connect_database_signals() -> void:
	if not is_instance_valid(database):
		return

	if database.has_signal("discoveries_changed"):
		if not database.is_connected(
			"discoveries_changed",
			_on_database_changed
		):
			database.connect(
				"discoveries_changed",
				_on_database_changed
			)

	if database.has_signal("waypoints_changed"):
		if not database.is_connected(
			"waypoints_changed",
			_on_database_changed
		):
			database.connect(
				"waypoints_changed",
				_on_database_changed
			)


func _on_database_changed() -> void:
	refresh_map_data()
	queue_redraw()


func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		find_player()

	if map_open:
		queue_redraw()


# ============================================================
# RESPONSIVE UI TRANSFORM
# ============================================================

func update_ui_transform() -> void:
	var width_ratio: float = size.x / DESIGN_SIZE.x
	var height_ratio: float = size.y / DESIGN_SIZE.y

	# Scale down to fit the available window.
	# Do not enlarge beyond the reference design size.
	ui_scale = minf(
		1.0,
		minf(width_ratio, height_ratio)
	)

	ui_scale = maxf(ui_scale, 0.01)

	var scaled_size: Vector2 = DESIGN_SIZE * ui_scale

	# Center the complete interface.
	ui_offset = (size - scaled_size) * 0.5

	position_waypoint_dialog()


func physical_to_design(position_value: Vector2) -> Vector2:
	return (position_value - ui_offset) / ui_scale


func position_waypoint_dialog() -> void:
	if not is_instance_valid(waypoint_dialog):
		return

	waypoint_dialog.scale = Vector2.ONE * ui_scale

	var dialog_position: Vector2 = (
		DESIGN_SIZE - waypoint_dialog.size
	) * 0.5

	waypoint_dialog.position = (
		ui_offset + dialog_position * ui_scale
	)


# ============================================================
# MAP OPEN / CLOSE
# ============================================================

func open_map() -> void:
	map_open = true
	visible = true

	if not is_instance_valid(player):
		find_player()

	if is_instance_valid(player):
		map_center = player.global_position

	refresh_map_data()
	update_ui_transform()

	grab_focus()
	queue_redraw()


func close_map() -> void:
	map_open = false
	dragging = false
	waypoint_dialog.visible = false
	visible = false


func refresh_map_data() -> void:
	if not is_instance_valid(database):
		return

	if database.has_method("get_discovered_planets"):
		var planet_result: Variant = database.call(
			"get_discovered_planets"
		)

		if planet_result is Array:
			discovered_planets = planet_result

	if database.has_method("get_waypoints"):
		var waypoint_result: Variant = database.call(
			"get_waypoints"
		)

		if waypoint_result is Array:
			waypoints = waypoint_result


# ============================================================
# GEOMETRY
# ============================================================

func get_left_rect() -> Rect2:
	return Rect2(
		Vector2(SIDE_MARGIN, TOP_HEIGHT + 12.0),
		Vector2(
			LEFT_WIDTH,
			DESIGN_SIZE.y - TOP_HEIGHT - BOTTOM_HEIGHT - 26.0
		)
	)


func get_right_rect() -> Rect2:
	return Rect2(
		Vector2(
			DESIGN_SIZE.x - SIDE_MARGIN - RIGHT_WIDTH,
			TOP_HEIGHT + 12.0
		),
		Vector2(
			RIGHT_WIDTH,
			DESIGN_SIZE.y - TOP_HEIGHT - BOTTOM_HEIGHT - 26.0
		)
	)


func get_map_panel_rect() -> Rect2:
	var left_edge: float = SIDE_MARGIN + LEFT_WIDTH + PANEL_GAP
	var right_edge: float = DESIGN_SIZE.x - SIDE_MARGIN - RIGHT_WIDTH - PANEL_GAP

	return Rect2(
		Vector2(left_edge, TOP_HEIGHT + 12.0),
		Vector2(
			maxf(right_edge - left_edge, 180.0),
			DESIGN_SIZE.y - TOP_HEIGHT - BOTTOM_HEIGHT - 26.0
		)
	)


func get_map_rect() -> Rect2:
	var panel: Rect2 = get_map_panel_rect()

	return Rect2(
		panel.position + Vector2(13.0, 48.0),
		panel.size - Vector2(26.0, 66.0)
	)


func world_to_screen(world_position: Vector2) -> Vector2:
	var rect: Rect2 = get_map_rect()
	var center: Vector2 = rect.position + rect.size * 0.5

	return center + (world_position - map_center) * zoom


func screen_to_world(screen_position: Vector2) -> Vector2:
	var rect: Rect2 = get_map_rect()
	var center: Vector2 = rect.position + rect.size * 0.5

	return map_center + (screen_position - center) / zoom


# ============================================================
# MAIN DRAW
# ============================================================

func _draw() -> void:
	if not map_open:
		return

	# Draw the background at the real window dimensions.
	draw_background()

	# Update the responsive transform.
	update_ui_transform()

	# Draw all other elements in the reference coordinate system.
	draw_set_transform(
		ui_offset,
		0.0,
		Vector2.ONE * ui_scale
	)

	draw_top_bar()
	draw_left_panel()
	draw_map_panel()
	draw_right_panel()
	draw_bottom_bar()

	# Reset transform.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ============================================================
# BACKGROUND
# ============================================================

func draw_background() -> void:
	draw_rect(
		Rect2(Vector2.ZERO, size),
		BG
	)

	draw_rect(
		Rect2(0.0, 0.0, size.x, 5.0),
		Color("#1B2A3A")
	)

	draw_rect(
		Rect2(0.0, 5.0, size.x, 1.0),
		Color("#34485B")
	)

	draw_rect(
		Rect2(0.0, size.y - 2.0, size.x, 2.0),
		EDGE_DARK
	)

	# Subtle vertical structural lines.
	for index: int in range(1, 9):
		var x: float = size.x * float(index) / 9.0

		draw_line(
			Vector2(x, 90.0),
			Vector2(x, size.y - 55.0),
			Color(0.15, 0.22, 0.31, 0.10),
			1.0
		)

	draw_corner_bracket(Vector2(8.0, 8.0), 1)
	draw_corner_bracket(Vector2(size.x - 8.0, 8.0), 2)
	draw_corner_bracket(Vector2(8.0, size.y - 8.0), 3)
	draw_corner_bracket(Vector2(size.x - 8.0, size.y - 8.0), 4)


func draw_corner_bracket(position_value: Vector2, corner: int) -> void:
	var horizontal: Vector2 = Vector2(20.0, 0.0)
	var vertical: Vector2 = Vector2(0.0, 20.0)

	if corner == 1:
		draw_line(position_value, position_value + horizontal, CYAN_DIM, 1.0)
		draw_line(position_value, position_value + vertical, CYAN_DIM, 1.0)

	elif corner == 2:
		draw_line(position_value, position_value - horizontal, CYAN_DIM, 1.0)
		draw_line(position_value, position_value + vertical, CYAN_DIM, 1.0)

	elif corner == 3:
		draw_line(position_value, position_value + horizontal, CYAN_DIM, 1.0)
		draw_line(position_value, position_value - vertical, CYAN_DIM, 1.0)

	else:
		draw_line(position_value, position_value - horizontal, CYAN_DIM, 1.0)
		draw_line(position_value, position_value - vertical, CYAN_DIM, 1.0)


# ============================================================
# PANEL DRAWING HELPERS
# ============================================================

func chamfer_points(rect: Rect2, cut: float) -> PackedVector2Array:
	var p: Vector2 = rect.position
	var e: Vector2 = rect.end

	return PackedVector2Array([
		Vector2(p.x + cut, p.y),
		Vector2(e.x - cut, p.y),
		Vector2(e.x, p.y + cut),
		Vector2(e.x, e.y - cut),
		Vector2(e.x - cut, e.y),
		Vector2(p.x + cut, e.y),
		Vector2(p.x, e.y - cut),
		Vector2(p.x, p.y + cut)
	])


func draw_polygon_outline(
	points: PackedVector2Array,
	color: Color,
	width: float = 1.0
) -> void:
	for index: int in range(points.size()):
		var next_index: int = (index + 1) % points.size()

		draw_line(
			points[index],
			points[next_index],
			color,
			width
		)


func draw_depth_panel(
	rect: Rect2,
	accent: Color = CYAN
) -> void:
	# Deep shadow.
	draw_colored_polygon(
		chamfer_points(
			Rect2(rect.position + Vector2(5.0, 7.0), rect.size),
			10.0
		),
		SHADOW
	)

	# Exterior metal chassis.
	var outer_points: PackedVector2Array = chamfer_points(rect, 10.0)

	draw_colored_polygon(
		outer_points,
		SHELL
	)

	draw_polygon_outline(
		outer_points,
		EDGE_DARK,
		2.0
	)

	# Recessed internal surface.
	var inside_rect: Rect2 = Rect2(
		rect.position + Vector2(3.0, 3.0),
		rect.size - Vector2(6.0, 6.0)
	)

	draw_colored_polygon(
		chamfer_points(inside_rect, 7.0),
		PANEL
	)

	# Inner bevel.
	draw_line(
		inside_rect.position + Vector2(9.0, 1.0),
		Vector2(inside_rect.end.x - 9.0, inside_rect.position.y + 1.0),
		EDGE_LIGHT,
		1.0
	)

	draw_line(
		Vector2(inside_rect.position.x + 1.0, inside_rect.position.y + 8.0),
		Vector2(inside_rect.position.x + 1.0, inside_rect.end.y - 8.0),
		Color("#304659"),
		1.0
	)

	draw_line(
		Vector2(inside_rect.position.x + 9.0, inside_rect.end.y - 1.0),
		Vector2(inside_rect.end.x - 9.0, inside_rect.end.y - 1.0),
		EDGE_DARK,
		1.0
	)

	# Accent light.
	draw_rect(
		Rect2(
			rect.position + Vector2(16.0, 1.0),
			Vector2(66.0, 2.0)
		),
		accent
	)

	# Corner fasteners.
	var corners: Array[Vector2] = [
		rect.position + Vector2(11.0, 11.0),
		rect.position + Vector2(rect.size.x - 11.0, 11.0),
		rect.position + Vector2(11.0, rect.size.y - 11.0),
		rect.position + rect.size - Vector2(11.0, 11.0)
	]

	for corner: Vector2 in corners:
		draw_circle(corner, 2.5, EDGE_DARK)
		draw_circle(corner, 1.0, MUTED_DARK)


func draw_module(
	rect: Rect2,
	accent: Color = CYAN
) -> void:
	# Shadow.
	draw_rect(
		Rect2(rect.position + Vector2(3.0, 4.0), rect.size),
		SHADOW
	)

	# Raised metal surface.
	draw_rect(rect, SHELL_DARK)

	draw_rect(
		Rect2(rect.position + Vector2(1.0, 1.0), rect.size - Vector2(2.0, 2.0)),
		PANEL_RAISED
	)

	# Recessed face.
	draw_rect(
		Rect2(rect.position + Vector2(3.0, 3.0), rect.size - Vector2(6.0, 6.0)),
		PANEL_INNER
	)

	# Top and bottom bevels.
	draw_line(
		rect.position + Vector2(4.0, 2.0),
		Vector2(rect.end.x - 4.0, rect.position.y + 2.0),
		EDGE_LIGHT,
		1.0
	)

	draw_line(
		Vector2(rect.position.x + 4.0, rect.end.y - 2.0),
		Vector2(rect.end.x - 4.0, rect.end.y - 2.0),
		EDGE_DARK,
		1.0
	)

	draw_rect(
		Rect2(rect.position + Vector2(3.0, 7.0), Vector2(2.0, rect.size.y - 14.0)),
		accent
	)

	# Upper-right indicator.
	draw_circle(
		rect.position + Vector2(rect.size.x - 11.0, 10.0),
		2.0,
		accent
	)


func draw_line_accent(
	position_value: Vector2,
	width: float,
	color: Color
) -> void:
	draw_rect(
		Rect2(position_value, Vector2(width, 2.0)),
		color
	)

	draw_rect(
		Rect2(position_value + Vector2(0.0, 3.0), Vector2(width * 0.55, 1.0)),
		Color(color.r, color.g, color.b, 0.25)
	)


# ============================================================
# TEXT AND TECHNICAL LABELS
# ============================================================

func draw_label(
	position_value: Vector2,
	content: String,
	font_size: int = 10,
	color: Color = WHITE,
	alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
	draw_string(
		ThemeDB.fallback_font,
		position_value,
		content,
		alignment,
		-1.0,
		font_size,
		color
	)


func draw_section_title(
	position_value: Vector2,
	title_text: String,
	subtitle: String
) -> void:
	draw_label(position_value, title_text, 11, WHITE)

	draw_label(
		position_value + Vector2(0.0, 16.0),
		subtitle,
		8,
		MUTED
	)


func draw_separator(x: float, y: float, width: float) -> void:
	draw_line(
		Vector2(x, y),
		Vector2(x + width, y),
		SEPARATOR,
		1.0
	)

	draw_rect(
		Rect2(x, y - 1.0, 28.0, 2.0),
		CYAN_DIM
	)


func draw_status_light(
	position_value: Vector2,
	color: Color,
	radius: float = 3.0
) -> void:
	draw_circle(
		position_value,
		radius + 3.0,
		Color(color.r, color.g, color.b, 0.12)
	)

	draw_circle(position_value, radius, color)
	draw_circle(position_value, radius * 0.4, WHITE)


func draw_meter(
	position_value: Vector2,
	width: float,
	value: float,
	accent: Color
) -> void:
	draw_rect(
		Rect2(position_value, Vector2(width, 5.0)),
		Color("#25364A")
	)

	draw_rect(
		Rect2(
			position_value,
			Vector2(width * clampf(value, 0.0, 1.0), 5.0)
		),
		accent
	)

	draw_rect(
		Rect2(position_value, Vector2(width * 0.25, 1.0)),
		Color(1.0, 1.0, 1.0, 0.3)
	)


# ============================================================
# TOP BAR
# ============================================================

func draw_top_bar() -> void:
	draw_rect(
		Rect2(0.0, 0.0, DESIGN_SIZE.x, TOP_HEIGHT),
		Color("#0D1622")
	)

	draw_rect(
		Rect2(0.0, TOP_HEIGHT - 2.0, DESIGN_SIZE.x, 2.0),
		EDGE_DARK
	)

	draw_line(
		Vector2(0.0, TOP_HEIGHT - 3.0),
		Vector2(DESIGN_SIZE.x, TOP_HEIGHT - 3.0),
		EDGE_LIGHT,
		1.0
	)

	# Hexagonal insignia.
	var emblem_position: Vector2 = Vector2(37.0, 33.0)

	var emblem: PackedVector2Array = PackedVector2Array([
		emblem_position + Vector2(0.0, -19.0),
		emblem_position + Vector2(16.0, -10.0),
		emblem_position + Vector2(16.0, 10.0),
		emblem_position + Vector2(0.0, 19.0),
		emblem_position + Vector2(-16.0, 10.0),
		emblem_position + Vector2(-16.0, -10.0)
	])

	draw_colored_polygon(emblem, SHELL_DARK)
	draw_polygon_outline(emblem, CYAN_DIM, 1.5)

	draw_line(
		emblem_position + Vector2(0.0, -11.0),
		emblem_position + Vector2(0.0, 11.0),
		CYAN,
		1.5
	)

	draw_line(
		emblem_position + Vector2(-9.0, 4.0),
		emblem_position + Vector2(9.0, 4.0),
		CYAN,
		1.5
	)

	draw_circle(emblem_position, 3.0, WHITE)

	# Brand.
	draw_label(
		Vector2(66.0, 29.0),
		"GALACTIC FRONTIER",
		15,
		WHITE
	)

	draw_label(
		Vector2(67.0, 46.0),
		"TACTICAL NAVIGATION SYSTEM",
		8,
		MUTED
	)

	# Center status module.
	var status_rect: Rect2 = Rect2(
		DESIGN_SIZE.x * 0.5 - 105.0,
		15.0,
		210.0,
		35.0
	)

	draw_module(status_rect, CYAN)

	draw_status_light(
		status_rect.position + Vector2(17.0, 17.0),
		GREEN,
		3.0
	)

	draw_label(
		status_rect.position + Vector2(30.0, 21.0),
		"NAVIGATION ONLINE",
		9,
		GREEN
	)

	# Right side.
	draw_label(
		Vector2(DESIGN_SIZE.x - 25.0, 28.0),
		"MAP TERMINAL",
		9,
		MUTED,
		HORIZONTAL_ALIGNMENT_RIGHT
	)

	draw_label(
		Vector2(DESIGN_SIZE.x - 25.0, 45.0),
		"M  /  CLOSE SYSTEM",
		9,
		CYAN,
		HORIZONTAL_ALIGNMENT_RIGHT
	)


# ============================================================
# LEFT CONTROL MODULE
# ============================================================

func draw_left_panel() -> void:
	var rect: Rect2 = get_left_rect()

	draw_depth_panel(rect, CYAN)

	var x: float = rect.position.x + 17.0
	var right: float = rect.end.x - 15.0

	draw_section_title(
		Vector2(x, rect.position.y + 29.0),
		"NAVIGATION CONTROL",
		"CHART CONFIGURATION"
	)

	draw_separator(x, rect.position.y + 62.0, right - x)

	# Scale module.
	var scale_rect: Rect2 = Rect2(
		x,
		rect.position.y + 76.0,
		right - x,
		77.0
	)

	draw_module(scale_rect, CYAN)

	draw_label(
		scale_rect.position + Vector2(12.0, 21.0),
		"CHART SCALE",
		8,
		MUTED
	)

	draw_label(
		scale_rect.position + Vector2(12.0, 48.0),
		str(snappedf(zoom, 0.001)) + "x",
		20,
		CYAN
	)

	draw_label(
		scale_rect.position + Vector2(scale_rect.size.x - 12.0, 47.0),
		"ZOOM",
		8,
		MUTED,
		HORIZONTAL_ALIGNMENT_RIGHT
	)

	# Discovery module.
	var discovery_rect: Rect2 = Rect2(
		x,
		rect.position.y + 165.0,
		right - x,
		101.0
	)

	draw_module(discovery_rect, CYAN)

	draw_label(
		discovery_rect.position + Vector2(12.0, 22.0),
		"DISCOVERY RECORD",
		8,
		MUTED
	)

	draw_label(
		discovery_rect.position + Vector2(12.0, 53.0),
		str(discovered_planets.size()).pad_zeros(3),
		25,
		WHITE
	)

	draw_label(
		discovery_rect.position + Vector2(65.0, 50.0),
		"KNOWN PLANETS",
		8,
		CYAN
	)

	draw_meter(
		discovery_rect.position + Vector2(12.0, 75.0),
		discovery_rect.size.x - 24.0,
		minf(float(discovered_planets.size()) / 30.0, 1.0),
		CYAN
	)

	# Waypoint module.
	var waypoint_rect: Rect2 = Rect2(
		x,
		rect.position.y + 278.0,
		right - x,
		81.0
	)

	draw_module(waypoint_rect, AMBER)

	draw_label(
		waypoint_rect.position + Vector2(12.0, 22.0),
		"PERSONAL NAVIGATION",
		8,
		MUTED
	)

	draw_label(
		waypoint_rect.position + Vector2(12.0, 54.0),
		str(waypoints.size()).pad_zeros(2),
		24,
		AMBER
	)

	draw_label(
		waypoint_rect.position + Vector2(65.0, 52.0),
		"SAVED WAYPOINTS",
		8,
		AMBER
	)

	# Legend.
	var legend_y: float = rect.position.y + 389.0

	draw_separator(x, legend_y, right - x)

	draw_label(
		Vector2(x, legend_y + 24.0),
		"MAP IDENTIFICATION",
		8,
		MUTED
	)

	draw_map_legend(
		Vector2(x + 6.0, legend_y + 48.0),
		CYAN,
		"DISCOVERED PLANET"
	)

	draw_map_legend(
		Vector2(x + 6.0, legend_y + 72.0),
		AMBER,
		"PLAYER VESSEL"
	)

	draw_map_legend(
		Vector2(x + 6.0, legend_y + 96.0),
		ORANGE,
		"WAYPOINT"
	)


func draw_map_legend(
	position_value: Vector2,
	color: Color,
	label_text: String
) -> void:
	draw_circle(
		position_value,
		5.0,
		Color(color.r, color.g, color.b, 0.15)
	)

	draw_circle(position_value, 2.5, color)

	draw_label(
		position_value + Vector2(13.0, 4.0),
		label_text,
		8,
		WHITE
	)


# ============================================================
# MAIN MAP PANEL
# ============================================================

func draw_map_panel() -> void:
	var panel: Rect2 = get_map_panel_rect()

	draw_depth_panel(panel, CYAN)

	# Header.
	draw_label(
		panel.position + Vector2(18.0, 24.0),
		"GALACTIC CHART",
		11,
		WHITE
	)

	draw_label(
		panel.position + Vector2(18.0, 38.0),
		"SPATIAL NAVIGATION / PLANETARY LOCATIONS",
		7,
		MUTED
	)

	# Header status.
	draw_status_light(
		Vector2(panel.end.x - 87.0, panel.position.y + 25.0),
		GREEN,
		2.5
	)

	draw_label(
		Vector2(panel.end.x - 75.0, panel.position.y + 29.0),
		"LIVE",
		8,
		GREEN
	)

	draw_line(
		Vector2(panel.position.x + 12.0, panel.position.y + 45.0),
		Vector2(panel.end.x - 12.0, panel.position.y + 45.0),
		SEPARATOR,
		1.0
	)

	var map_rect: Rect2 = get_map_rect()

	draw_map_glass(map_rect)
	draw_map_grid(map_rect)
	draw_map_corner_details(map_rect)

	# Discovered planets.
	for planet_data: Variant in discovered_planets:
		if not planet_data is Dictionary:
			continue

		var planet: Dictionary = planet_data as Dictionary

		var world_position: Vector2 = Vector2(
			float(planet.get("x", 0.0)),
			float(planet.get("y", 0.0))
		)

		var screen_position: Vector2 = world_to_screen(world_position)

		if map_rect.has_point(screen_position):
			var selected: bool = (
				str(selected_planet.get("id", "")) ==
				str(planet.get("id", ""))
			)

			draw_planet_marker(
				screen_position,
				str(planet.get("name", "UNKNOWN")),
				selected
			)

	# Saved waypoints.
	for waypoint_data: Variant in waypoints:
		if not waypoint_data is Dictionary:
			continue

		var waypoint: Dictionary = waypoint_data as Dictionary

		var world_position: Vector2 = Vector2(
			float(waypoint.get("x", 0.0)),
			float(waypoint.get("y", 0.0))
		)

		var screen_position: Vector2 = world_to_screen(world_position)

		if map_rect.has_point(screen_position):
			var selected: bool = (
				str(selected_waypoint.get("id", "")) ==
				str(waypoint.get("id", ""))
			)

			draw_waypoint_marker(
				screen_position,
				str(waypoint.get("name", "WAYPOINT")),
				selected
			)

	# Active route.
	draw_active_route(map_rect)

	# Actual current ship position.
	if is_instance_valid(player):
		var ship_position: Vector2 = world_to_screen(
			player.global_position
		)

		if map_rect.has_point(ship_position):
			draw_ship_marker(ship_position, player.global_rotation)

	# Off-screen target indicator.
	draw_offscreen_target(map_rect)

	# Map footer.
	draw_label(
		Vector2(panel.position.x + 17.0, panel.end.y - 12.0),
		"COORDINATE GRID   /   MANUAL NAVIGATION",
		7,
		MUTED
	)

	draw_label(
		Vector2(panel.end.x - 17.0, panel.end.y - 12.0),
		"PLANETS: " + str(discovered_planets.size()),
		7,
		CYAN,
		HORIZONTAL_ALIGNMENT_RIGHT
	)


# ============================================================
# MAP GLASS
# ============================================================

func draw_map_glass(rect: Rect2) -> void:
	draw_rect(rect, MAP_GLASS)

	# Subtle horizontal glass illumination.
	for band: int in range(12):
		var band_height: float = rect.size.y / 12.0

		var band_rect: Rect2 = Rect2(
			rect.position + Vector2(0.0, band * band_height),
			Vector2(rect.size.x, band_height)
		)

		var alpha: float = 0.012 * float(12 - band) / 12.0

		draw_rect(
			band_rect,
			Color(0.12, 0.45, 0.58, alpha)
		)

	draw_rect(
		rect,
		Color("#244153"),
		false,
		1.0
	)

	draw_line(
		rect.position + Vector2(8.0, 1.0),
		Vector2(rect.end.x - 8.0, rect.position.y + 1.0),
		Color(0.35, 0.79, 0.94, 0.25),
		1.0
	)


# ============================================================
# MAP GRID
# ============================================================

func draw_map_grid(rect: Rect2) -> void:
	var spacing: float = 80.0

	var center: Vector2 = rect.position + rect.size * 0.5

	var first_x: float = center.x
	while first_x > rect.position.x:
		first_x -= spacing

	var x: float = first_x
	var index: int = 0

	while x < rect.end.x:
		var alpha: float = 0.18 if index % 4 == 0 else 0.08

		draw_line(
			Vector2(x, rect.position.y),
			Vector2(x, rect.end.y),
			Color(0.27, 0.57, 0.69, alpha),
			1.0
		)

		if index % 4 == 0:
			draw_line(
				Vector2(x, rect.position.y),
				Vector2(x, rect.position.y + 5.0),
				CYAN_DIM,
				1.0
			)

		x += spacing
		index += 1

	var first_y: float = center.y
	while first_y > rect.position.y:
		first_y -= spacing

	var y: float = first_y
	index = 0

	while y < rect.end.y:
		var alpha: float = 0.18 if index % 4 == 0 else 0.08

		draw_line(
			Vector2(rect.position.x, y),
			Vector2(rect.end.x, y),
			Color(0.27, 0.57, 0.69, alpha),
			1.0
		)

		if index % 4 == 0:
			draw_line(
				Vector2(rect.position.x, y),
				Vector2(rect.position.x + 5.0, y),
				CYAN_DIM,
				1.0
			)

		y += spacing
		index += 1

	# Central reference axes.
	draw_line(
		Vector2(center.x, rect.position.y),
		Vector2(center.x, rect.end.y),
		Color(0.27, 0.68, 0.83, 0.18),
		1.0
	)

	draw_line(
		Vector2(rect.position.x, center.y),
		Vector2(rect.end.x, center.y),
		Color(0.27, 0.68, 0.83, 0.18),
		1.0
	)

	draw_circle(center, 3.0, Color(CYAN.r, CYAN.g, CYAN.b, 0.35))
	draw_circle(center, 1.0, CYAN)


func draw_map_corner_details(rect: Rect2) -> void:
	var length: float = 17.0
	var color: Color = CYAN_DIM

	var corners: Array[Vector2] = [
		rect.position + Vector2(5.0, 5.0),
		Vector2(rect.end.x - 5.0, rect.position.y + 5.0),
		Vector2(rect.position.x + 5.0, rect.end.y - 5.0),
		rect.end - Vector2(5.0, 5.0)
	]

	draw_line(corners[0], corners[0] + Vector2(length, 0.0), color, 1.5)
	draw_line(corners[0], corners[0] + Vector2(0.0, length), color, 1.5)

	draw_line(corners[1], corners[1] - Vector2(length, 0.0), color, 1.5)
	draw_line(corners[1], corners[1] + Vector2(0.0, length), color, 1.5)

	draw_line(corners[2], corners[2] + Vector2(length, 0.0), color, 1.5)
	draw_line(corners[2], corners[2] - Vector2(0.0, length), color, 1.5)

	draw_line(corners[3], corners[3] - Vector2(length, 0.0), color, 1.5)
	draw_line(corners[3], corners[3] - Vector2(0.0, length), color, 1.5)


# ============================================================
# PLANET MARKERS
# ============================================================

func draw_planet_marker(
	position_value: Vector2,
	planet_name: String,
	selected: bool
) -> void:
	var radius: float = 10.0 if selected else 7.0

	draw_circle(
		position_value,
		radius + 8.0,
		Color(CYAN.r, CYAN.g, CYAN.b, 0.055)
	)

	draw_arc(
		position_value,
		radius + 3.0,
		0.0,
		TAU,
		36,
		Color(CYAN.r, CYAN.g, CYAN.b, 0.7),
		1.0
	)

	draw_circle(
		position_value,
		radius,
		Color(CYAN.r, CYAN.g, CYAN.b, 0.16)
	)

	draw_circle(
		position_value,
		radius * 0.55,
		CYAN
	)

	draw_circle(position_value, 2.0, WHITE)

	draw_line(
		position_value + Vector2(radius + 5.0, 0.0),
		position_value + Vector2(radius + 11.0, 0.0),
		CYAN,
		1.0
	)

	draw_map_label(
		position_value + Vector2(radius + 15.0, 4.0),
		planet_name.to_upper(),
		CYAN,
		selected
	)


# ============================================================
# WAYPOINT MARKERS
# ============================================================

func draw_waypoint_marker(
	position_value: Vector2,
	waypoint_name: String,
	selected: bool
) -> void:
	var marker_color: Color = AMBER if selected else ORANGE

	draw_circle(
		position_value,
		17.0,
		Color(marker_color.r, marker_color.g, marker_color.b, 0.045)
	)

	var diamond: PackedVector2Array = PackedVector2Array([
		position_value + Vector2(0.0, -9.0),
		position_value + Vector2(9.0, 0.0),
		position_value + Vector2(0.0, 9.0),
		position_value + Vector2(-9.0, 0.0)
	])

	draw_colored_polygon(
		diamond,
		Color(marker_color.r, marker_color.g, marker_color.b, 0.20)
	)

	draw_polygon_outline(diamond, marker_color, 1.5)

	draw_circle(position_value, 2.5, marker_color)

	draw_line(
		position_value + Vector2(-14.0, 0.0),
		position_value + Vector2(-10.0, 0.0),
		marker_color,
		1.0
	)

	draw_line(
		position_value + Vector2(10.0, 0.0),
		position_value + Vector2(14.0, 0.0),
		marker_color,
		1.0
	)

	draw_map_label(
		position_value + Vector2(15.0, 4.0),
		waypoint_name.to_upper(),
		marker_color,
		selected
	)


func draw_map_label(
	position_value: Vector2,
	text_value: String,
	accent: Color,
	selected: bool
) -> void:
	var text_width: float = ThemeDB.fallback_font.get_string_size(
		text_value,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		8
	).x

	var plate_rect: Rect2 = Rect2(
		position_value - Vector2(4.0, 11.0),
		Vector2(text_width + 9.0, 16.0)
	)

	draw_rect(plate_rect, Color("#07111C"))

	draw_rect(
		Rect2(plate_rect.position, Vector2(2.0, plate_rect.size.y)),
		accent
	)

	draw_label(
		position_value,
		text_value,
		8,
		WHITE if selected else accent
	)


# ============================================================
# PLAYER SHIP MARKER
# ============================================================

func draw_ship_marker(
	position_value: Vector2,
	rotation_value: float
) -> void:
	var forward: Vector2 = Vector2.UP.rotated(rotation_value)
	var side: Vector2 = forward.orthogonal()

	draw_circle(
		position_value,
		19.0,
		Color(AMBER.r, AMBER.g, AMBER.b, 0.06)
	)

	draw_arc(
		position_value,
		17.0,
		0.0,
		TAU,
		40,
		Color(AMBER.r, AMBER.g, AMBER.b, 0.6),
		1.0
	)

	var triangle: PackedVector2Array = PackedVector2Array([
		position_value + forward * 13.0,
		position_value - forward * 9.0 + side * 7.0,
		position_value - forward * 5.0,
		position_value - forward * 9.0 - side * 7.0
	])

	draw_colored_polygon(triangle, AMBER)
	draw_polygon_outline(triangle, WHITE, 1.0)

	draw_circle(position_value, 2.0, WHITE)

	draw_label(
		position_value + Vector2(22.0, -11.0),
		"PLAYER",
		8,
		AMBER
	)


# ============================================================
# ACTIVE ROUTE
# ============================================================

func get_selected_target_position() -> Vector2:
	if not selected_waypoint.is_empty():
		return Vector2(
			float(selected_waypoint.get("x", 0.0)),
			float(selected_waypoint.get("y", 0.0))
		)

	if not selected_planet.is_empty():
		return Vector2(
			float(selected_planet.get("x", 0.0)),
			float(selected_planet.get("y", 0.0))
		)

	return Vector2.ZERO


func draw_active_route(map_rect: Rect2) -> void:
	if not is_instance_valid(player):
		return

	if selected_waypoint.is_empty() and selected_planet.is_empty():
		return

	var start: Vector2 = world_to_screen(player.global_position)
	var finish: Vector2 = world_to_screen(
		get_selected_target_position()
	)

	if map_rect.has_point(start) and map_rect.has_point(finish):
		draw_route_dashes(
			start,
			finish,
			Color(AMBER.r, AMBER.g, AMBER.b, 0.65),
			7.0,
			5.0
		)


func draw_route_dashes(
	start: Vector2,
	finish: Vector2,
	color: Color,
	dash_length: float,
	gap_length: float
) -> void:
	var direction: Vector2 = finish - start
	var total_length: float = direction.length()

	if total_length <= 0.1:
		return

	direction = direction.normalized()

	var distance: float = 0.0

	while distance < total_length:
		var dash_end: float = minf(
			distance + dash_length,
			total_length
		)

		draw_line(
			start + direction * distance,
			start + direction * dash_end,
			color,
			1.4
		)

		distance += dash_length + gap_length


func draw_offscreen_target(map_rect: Rect2) -> void:
	if selected_waypoint.is_empty() and selected_planet.is_empty():
		return

	var target: Vector2 = world_to_screen(
		get_selected_target_position()
	)

	if map_rect.has_point(target):
		return

	var center: Vector2 = map_rect.position + map_rect.size * 0.5
	var direction: Vector2 = target - center

	if direction.length_squared() < 0.01:
		return

	var usable_size: Vector2 = map_rect.size * 0.5 - Vector2(18.0, 18.0)

	var scale_x: float = usable_size.x / maxf(absf(direction.x), 0.001)
	var scale_y: float = usable_size.y / maxf(absf(direction.y), 0.001)

	var scale_value: float = minf(scale_x, scale_y)

	var edge_position: Vector2 = center + direction * scale_value

	var diamond: PackedVector2Array = PackedVector2Array([
		edge_position + Vector2(0.0, -7.0),
		edge_position + Vector2(7.0, 0.0),
		edge_position + Vector2(0.0, 7.0),
		edge_position + Vector2(-7.0, 0.0)
	])

	draw_colored_polygon(diamond, AMBER)
	draw_polygon_outline(diamond, WHITE, 1.0)

	draw_label(
		edge_position + Vector2(12.0, 4.0),
		"TARGET",
		8,
		AMBER
	)


# ============================================================
# RIGHT INFORMATION MODULE
# ============================================================

func draw_right_panel() -> void:
	var rect: Rect2 = get_right_rect()

	draw_depth_panel(rect, AMBER)

	var x: float = rect.position.x + 17.0
	var right: float = rect.end.x - 15.0

	draw_section_title(
		Vector2(x, rect.position.y + 29.0),
		"MISSION TELEMETRY",
		"SELECTED LOCATION DATA"
	)

	draw_separator(x, rect.position.y + 62.0, right - x)

	if not selected_waypoint.is_empty():
		draw_waypoint_information(x, rect.position.y + 80.0, right - x)

	elif not selected_planet.is_empty():
		draw_planet_information(x, rect.position.y + 80.0, right - x)

	else:
		draw_vessel_information(x, rect.position.y + 80.0, right - x)


func draw_waypoint_information(
	x: float,
	y: float,
	width: float
) -> void:
	var target_position: Vector2 = Vector2(
		float(selected_waypoint.get("x", 0.0)),
		float(selected_waypoint.get("y", 0.0))
	)

	var target_name: String = str(
		selected_waypoint.get("name", "WAYPOINT")
	)

	# Selected target card.
	var target_rect: Rect2 = Rect2(
		Vector2(x, y),
		Vector2(width, 115.0)
	)

	draw_module(target_rect, AMBER)

	draw_label(
		target_rect.position + Vector2(12.0, 21.0),
		"ACTIVE NAVIGATION TARGET",
		7,
		MUTED
	)

	draw_label(
		target_rect.position + Vector2(12.0, 51.0),
		target_name.to_upper(),
		14,
		AMBER
	)

	draw_label(
		target_rect.position + Vector2(12.0, 78.0),
		"WAYPOINT ID",
		7,
		MUTED
	)

	draw_label(
		target_rect.position + Vector2(12.0, 98.0),
		str(selected_waypoint.get("id", "---")),
		9,
		WHITE
	)

	# Coordinates.
	var coordinate_y: float = y + 139.0

	draw_label(
		Vector2(x, coordinate_y),
		"TARGET COORDINATES",
		8,
		MUTED
	)

	draw_coordinate_readout(
		Vector2(x, coordinate_y + 22.0),
		target_position
	)

	draw_separator(x, coordinate_y + 63.0, width)

	# Live distance.
	var telemetry_y: float = coordinate_y + 90.0

	draw_label(
		Vector2(x, telemetry_y),
		"CURRENT DISTANCE",
		8,
		MUTED
	)

	if is_instance_valid(player):
		var distance: float = player.global_position.distance_to(
			target_position
		)

		draw_label(
			Vector2(x, telemetry_y + 27.0),
			format_distance(distance),
			21,
			AMBER
		)

		var bearing: float = rad_to_deg(
			(target_position - player.global_position).angle()
		)

		draw_label(
			Vector2(x, telemetry_y + 49.0),
			"BEARING  " + str(roundi(fposmod(bearing, 360.0))) + "°",
			8,
			WHITE
		)

	draw_separator(x, telemetry_y + 72.0, width)

	draw_label(
		Vector2(x, telemetry_y + 99.0),
		"DELETE KEY  /  REMOVE TARGET",
		7,
		ORANGE
	)

	draw_label(
		Vector2(x, telemetry_y + 116.0),
		"DATA SAVED AUTOMATICALLY",
		7,
		MUTED
	)


func draw_planet_information(
	x: float,
	y: float,
	width: float
) -> void:
	var planet_position: Vector2 = Vector2(
		float(selected_planet.get("x", 0.0)),
		float(selected_planet.get("y", 0.0))
	)

	var planet_name: String = str(
		selected_planet.get("name", "UNKNOWN")
	)

	var planet_class: String = str(
		selected_planet.get("class", "UNKNOWN")
	)

	var info_rect: Rect2 = Rect2(
		Vector2(x, y),
		Vector2(width, 115.0)
	)

	draw_module(info_rect, CYAN)

	draw_label(
		info_rect.position + Vector2(12.0, 21.0),
		"DISCOVERED CELESTIAL BODY",
		7,
		MUTED
	)

	draw_label(
		info_rect.position + Vector2(12.0, 50.0),
		planet_name.to_upper(),
		14,
		CYAN
	)

	draw_label(
		info_rect.position + Vector2(12.0, 80.0),
		"PLANET CLASS",
		7,
		MUTED
	)

	draw_label(
		info_rect.position + Vector2(12.0, 99.0),
		planet_class.to_upper(),
		9,
		WHITE
	)

	var coordinate_y: float = y + 140.0

	draw_label(
		Vector2(x, coordinate_y),
		"GALACTIC COORDINATES",
		8,
		MUTED
	)

	draw_coordinate_readout(
		Vector2(x, coordinate_y + 22.0),
		planet_position
	)

	draw_separator(x, coordinate_y + 63.0, width)

	if is_instance_valid(player):
		var distance: float = player.global_position.distance_to(
			planet_position
		)

		draw_label(
			Vector2(x, coordinate_y + 91.0),
			"DISTANCE FROM VESSEL",
			8,
			MUTED
		)

		draw_label(
			Vector2(x, coordinate_y + 120.0),
			format_distance(distance),
			17,
			CYAN
		)


func draw_vessel_information(
	x: float,
	y: float,
	width: float
) -> void:
	var vessel_rect: Rect2 = Rect2(
		Vector2(x, y),
		Vector2(width, 120.0)
	)

	draw_module(vessel_rect, AMBER)

	draw_label(
		vessel_rect.position + Vector2(12.0, 22.0),
		"CURRENT VESSEL",
		8,
		MUTED
	)

	draw_label(
		vessel_rect.position + Vector2(12.0, 52.0),
		"PLAYER SHIP",
		16,
		AMBER
	)

	draw_status_light(
		vessel_rect.position + Vector2(17.0, 86.0),
		GREEN
	)

	draw_label(
		vessel_rect.position + Vector2(30.0, 90.0),
		"POSITION TRACKING ACTIVE",
		7,
		GREEN
	)

	if is_instance_valid(player):
		var coordinate_y: float = y + 149.0

		draw_label(
			Vector2(x, coordinate_y),
			"CURRENT COORDINATES",
			8,
			MUTED
		)

		draw_coordinate_readout(
			Vector2(x, coordinate_y + 23.0),
			player.global_position
		)

	draw_separator(x, y + 220.0, width)

	draw_label(
		Vector2(x, y + 250.0),
		"MAP INTERACTION",
		8,
		MUTED
	)

	draw_label(
		Vector2(x, y + 275.0),
		"SELECT A DISCOVERED PLANET",
		8,
		WHITE
	)

	draw_label(
		Vector2(x, y + 293.0),
		"OR CLICK EMPTY SPACE TO",
		8,
		WHITE
	)

	draw_label(
		Vector2(x, y + 311.0),
		"CREATE A NEW WAYPOINT.",
		8,
		AMBER
	)


func draw_coordinate_readout(
	position_value: Vector2,
	coordinates: Vector2
) -> void:
	draw_module(
		Rect2(position_value, Vector2(102.0, 38.0)),
		CYAN
	)

	draw_label(
		position_value + Vector2(9.0, 15.0),
		"X",
		7,
		MUTED
	)

	draw_label(
		position_value + Vector2(25.0, 26.0),
		str(roundi(coordinates.x)),
		10,
		WHITE
	)

	draw_module(
		Rect2(position_value + Vector2(111.0, 0.0), Vector2(102.0, 38.0)),
		CYAN
	)

	draw_label(
		position_value + Vector2(120.0, 15.0),
		"Y",
		7,
		MUTED
	)

	draw_label(
		position_value + Vector2(136.0, 26.0),
		str(roundi(coordinates.y)),
		10,
		WHITE
	)


# ============================================================
# BOTTOM CONTROL STRIP
# ============================================================

func draw_bottom_bar() -> void:
	var y: float = DESIGN_SIZE.y - BOTTOM_HEIGHT

	draw_rect(
		Rect2(0.0, y, DESIGN_SIZE.x, BOTTOM_HEIGHT),
		Color("#0D1622")
	)

	draw_line(
		Vector2(0.0, y),
		Vector2(DESIGN_SIZE.x, y),
		EDGE_LIGHT,
		1.0
	)

	draw_line(
		Vector2(0.0, y + 2.0),
		Vector2(DESIGN_SIZE.x, y + 2.0),
		EDGE_DARK,
		1.0
	)

	draw_control_hint(
		Vector2(20.0, y + 25.0),
		"LMB",
		"SELECT / CREATE"
	)

	draw_control_hint(
		Vector2(205.0, y + 25.0),
		"MMB",
		"PAN CHART"
	)

	draw_control_hint(
		Vector2(355.0, y + 25.0),
		"WHEEL",
		"ZOOM"
	)

	draw_control_hint(
		Vector2(490.0, y + 25.0),
		"DELETE",
		"REMOVE WAYPOINT"
	)

	draw_label(
		Vector2(DESIGN_SIZE.x - 20.0, y + 25.0),
		"GALACTIC FRONTIER  /  NAV",
		8,
		MUTED,
		HORIZONTAL_ALIGNMENT_RIGHT
	)


func draw_control_hint(
	position_value: Vector2,
	key_text: String,
	description: String
) -> void:
	var width: float = ThemeDB.fallback_font.get_string_size(
		key_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		8
	).x + 13.0

	draw_module(
		Rect2(position_value, Vector2(width, 22.0)),
		CYAN_DIM
	)

	draw_label(
		position_value + Vector2(6.0, 15.0),
		key_text,
		8,
		CYAN
	)

	draw_label(
		position_value + Vector2(width + 7.0, 15.0),
		description,
		8,
		MUTED
	)


# ============================================================
# WAYPOINT NAMING WINDOW
# ============================================================

func create_waypoint_dialog() -> void:
	waypoint_dialog = PanelContainer.new()
	waypoint_dialog.name = "WaypointNameDialog"

	waypoint_dialog.custom_minimum_size = Vector2(370.0, 190.0)
	waypoint_dialog.size = Vector2(370.0, 190.0)

	waypoint_dialog.visible = false
	waypoint_dialog.z_index = 30
	waypoint_dialog.mouse_filter = Control.MOUSE_FILTER_STOP

	var panel_style: StyleBoxFlat = StyleBoxFlat.new()

	panel_style.bg_color = Color("#101C2A")
	panel_style.border_color = CYAN_DIM
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(4)
	panel_style.set_content_margin_all(16)

	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.7)
	panel_style.shadow_size = 12
	panel_style.shadow_offset = Vector2(0.0, 7.0)

	waypoint_dialog.add_theme_stylebox_override(
		"panel",
		panel_style
	)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	waypoint_dialog.add_child(content)

	var title: Label = Label.new()
	title.text = "REGISTER NAVIGATION TARGET"
	title.add_theme_color_override("font_color", CYAN)
	title.add_theme_font_size_override("font_size", 13)
	content.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "ASSIGN A NAME TO THE SELECTED COORDINATES"
	subtitle.add_theme_color_override("font_color", MUTED)
	subtitle.add_theme_font_size_override("font_size", 8)
	content.add_child(subtitle)

	waypoint_name_input = LineEdit.new()
	waypoint_name_input.placeholder_text = "Enter waypoint designation..."
	waypoint_name_input.custom_minimum_size = Vector2(0.0, 34.0)
	waypoint_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	waypoint_name_input.add_theme_color_override(
		"font_color",
		WHITE
	)

	waypoint_name_input.add_theme_color_override(
		"font_placeholder_color",
		MUTED
	)

	var input_style: StyleBoxFlat = StyleBoxFlat.new()
	input_style.bg_color = Color("#07111C")
	input_style.border_color = Color("#344B60")
	input_style.set_border_width_all(1)
	input_style.set_content_margin_all(7)

	waypoint_name_input.add_theme_stylebox_override(
		"normal",
		input_style
	)

	waypoint_name_input.text_submitted.connect(
		_on_waypoint_name_submitted
	)

	content.add_child(waypoint_name_input)

	var button_row: HBoxContainer = HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_END
	button_row.add_theme_constant_override("separation", 8)
	content.add_child(button_row)

	var cancel_button: Button = Button.new()
	cancel_button.text = "CANCEL"
	cancel_button.custom_minimum_size = Vector2(90.0, 30.0)
	cancel_button.pressed.connect(_cancel_waypoint_creation)
	button_row.add_child(cancel_button)

	var create_button: Button = Button.new()
	create_button.text = "REGISTER"
	create_button.custom_minimum_size = Vector2(105.0, 30.0)
	create_button.pressed.connect(_confirm_waypoint_creation)
	button_row.add_child(create_button)

	add_child(waypoint_dialog)

	position_waypoint_dialog()


func show_waypoint_dialog(world_position: Vector2) -> void:
	pending_waypoint_position = world_position

	waypoint_name_input.text = ""

	position_waypoint_dialog()

	waypoint_dialog.visible = true
	waypoint_name_input.grab_focus()


func _on_waypoint_name_submitted(_text: String) -> void:
	_confirm_waypoint_creation()


func _confirm_waypoint_creation() -> void:
	if not is_instance_valid(database):
		push_error("ExplorationDatabase is unavailable.")
		return

	if not database.has_method("create_waypoint"):
		push_error("ExplorationDatabase does not support waypoint creation.")
		return

	var waypoint_name: String = waypoint_name_input.text.strip_edges()

	if waypoint_name.is_empty():
		waypoint_name = "Waypoint"

	var result: Variant = database.call(
		"create_waypoint",
		waypoint_name,
		pending_waypoint_position
	)

	if result is Dictionary:
		selected_waypoint = result as Dictionary
		selected_planet.clear()

	refresh_map_data()

	waypoint_dialog.visible = false
	queue_redraw()


func _cancel_waypoint_creation() -> void:
	waypoint_dialog.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		update_ui_transform()
		queue_redraw()


# ============================================================
# WAYPOINT DELETION
# ============================================================

func delete_selected_waypoint() -> void:
	if selected_waypoint.is_empty():
		return

	if not is_instance_valid(database):
		return

	if not database.has_method("delete_waypoint"):
		return

	var waypoint_id: String = str(
		selected_waypoint.get("id", "")
	)

	if waypoint_id.is_empty():
		return

	database.call(
		"delete_waypoint",
		waypoint_id
	)

	selected_waypoint.clear()

	refresh_map_data()
	queue_redraw()


# ============================================================
# CLICK SELECTION
# ============================================================

func select_or_create_waypoint(screen_position: Vector2) -> void:
	var closest_planet: Dictionary = {}
	var closest_waypoint: Dictionary = {}

	var closest_planet_distance: float = 18.0
	var closest_waypoint_distance: float = 20.0

	# Check discovered planets.
	for planet_data: Variant in discovered_planets:
		if not planet_data is Dictionary:
			continue

		var planet: Dictionary = planet_data as Dictionary

		var world_position: Vector2 = Vector2(
			float(planet.get("x", 0.0)),
			float(planet.get("y", 0.0))
		)

		var distance: float = world_to_screen(
			world_position
		).distance_to(screen_position)

		if distance < closest_planet_distance:
			closest_planet_distance = distance
			closest_planet = planet

	# Check existing waypoints.
	for waypoint_data: Variant in waypoints:
		if not waypoint_data is Dictionary:
			continue

		var waypoint: Dictionary = waypoint_data as Dictionary

		var world_position: Vector2 = Vector2(
			float(waypoint.get("x", 0.0)),
			float(waypoint.get("y", 0.0))
		)

		var distance: float = world_to_screen(
			world_position
		).distance_to(screen_position)

		if distance < closest_waypoint_distance:
			closest_waypoint_distance = distance
			closest_waypoint = waypoint

	# Prioritize the closest marker.
	if not closest_planet.is_empty() or not closest_waypoint.is_empty():
		if not closest_planet.is_empty() and not closest_waypoint.is_empty():
			if closest_planet_distance <= closest_waypoint_distance:
				selected_planet = closest_planet
				selected_waypoint.clear()
			else:
				selected_waypoint = closest_waypoint
				selected_planet.clear()

		elif not closest_planet.is_empty():
			selected_planet = closest_planet
			selected_waypoint.clear()

		else:
			selected_waypoint = closest_waypoint
			selected_planet.clear()

		queue_redraw()
		return

	# Empty map space creates a waypoint.
	selected_planet.clear()
	selected_waypoint.clear()

	show_waypoint_dialog(
		screen_to_world(screen_position)
	)

	queue_redraw()


# ============================================================
# DISTANCE FORMATTING
# ============================================================

func format_distance(distance: float) -> String:
	if distance >= 1000000.0:
		return str(snappedf(distance / 1000000.0, 0.01)) + " M units"

	if distance >= 1000.0:
		return str(snappedf(distance / 1000.0, 0.01)) + " K units"

	return str(roundi(distance)) + " units"


# ============================================================
# INPUT
# ============================================================

func _gui_input(event: InputEvent) -> void:
	if not map_open:
		return

	var map_rect: Rect2 = get_map_rect()

	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton

		var pointer_position: Vector2 = physical_to_design(
			mouse.position
		)

		# Middle mouse: pan.
		if mouse.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = mouse.pressed
			last_mouse_position = pointer_position
			accept_event()
			return

		# Zoom in around cursor.
		if mouse.button_index == MOUSE_BUTTON_WHEEL_UP and mouse.pressed:
			if map_rect.has_point(pointer_position):
				zoom_around_cursor(pointer_position, 1.2)
				accept_event()
			return

		# Zoom out around cursor.
		if mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse.pressed:
			if map_rect.has_point(pointer_position):
				zoom_around_cursor(pointer_position, 1.0 / 1.2)
				accept_event()
			return

		# Select or register a waypoint.
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
			if map_rect.has_point(pointer_position):
				select_or_create_waypoint(pointer_position)
				accept_event()
			return

	if event is InputEventMouseMotion and dragging:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion

		var current_position: Vector2 = physical_to_design(
			motion.position
		)

		var movement: Vector2 = current_position - last_mouse_position

		map_center -= movement / zoom
		last_mouse_position = current_position

		queue_redraw()
		accept_event()


func zoom_around_cursor(
	cursor_position: Vector2,
	factor: float
) -> void:
	var world_under_cursor: Vector2 = screen_to_world(
		cursor_position
	)

	zoom = clampf(
		zoom * factor,
		minimum_zoom,
		maximum_zoom
	)

	var rect: Rect2 = get_map_rect()
	var center: Vector2 = rect.position + rect.size * 0.5

	map_center = world_under_cursor - (
		cursor_position - center
	) / zoom

	queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if not map_open:
		return

	if not event.pressed or event.echo:
		return

	if event.keycode == KEY_DELETE:
		delete_selected_waypoint()
		get_viewport().set_input_as_handled()
