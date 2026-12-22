
extends Control

# GALACTIC FRONTIER - TACTICAL AMMUNITION DISPLAY

var current_ammo: int = 0
var maximum_ammo: int = 500

var hud_font: Font = ThemeDB.fallback_font

const CYAN: Color = Color("#54D9EC")
const WHITE: Color = Color("#E7F8FC")
const MUTED: Color = Color("#8299A5")
const PANEL: Color = Color("#09131B")
const BORDER: Color = Color("#31505E")
const EMPTY_BAR: Color = Color("#263B47")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)

	offset_left = -310.0
	offset_top = -145.0
	offset_right = -20.0
	offset_bottom = -20.0

	Economy.ammunition_changed.connect(update_ammunition)

	current_ammo = Economy.ammunition
	maximum_ammo = Economy.maximum_ammunition

	queue_redraw()


func update_ammunition(amount: int) -> void:
	current_ammo = amount
	maximum_ammo = Economy.maximum_ammunition
	queue_redraw()


func _draw() -> void:
	var panel_size: Vector2 = size

	var ratio: float = clampf(
		float(current_ammo) / maxf(float(maximum_ammo), 1.0),
		0.0,
		1.0
	)

	var status_color: Color = CYAN
	var status_text: String = "ONLINE"
	var supply_text: String = "SUPPLY " + str(roundi(ratio * 100.0)) + "%"

	if current_ammo <= 0:
		status_color = Color("#FF4545")
		status_text = "EMPTY"
		supply_text = "NO AMMUNITION"

	elif ratio <= 0.2:
		status_color = Color("#FFB347")
		status_text = "LOW SUPPLY"

	# Background
	draw_rect(
		Rect2(Vector2.ZERO, panel_size),
		PANEL
	)

	# Outer border
	draw_rect(
		Rect2(Vector2.ZERO, panel_size),
		BORDER,
		false,
		1.0
	)

	# Cyan top accent
	draw_rect(
		Rect2(0.0, 0.0, 65.0, 2.0),
		CYAN
	)

	# Header
	draw_string(
		hud_font,
		Vector2(13.0, 23.0),
		"WEAPON CONTROL",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		MUTED
	)

	draw_string(
		hud_font,
		Vector2(panel_size.x - 55.0, 23.0),
		"MG-01",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		CYAN
	)

	# Divider
	draw_line(
		Vector2(12.0, 34.0),
		Vector2(panel_size.x - 12.0, 34.0),
		BORDER,
		1.0
	)

	# Ammunition label
	draw_string(
		hud_font,
		Vector2(13.0, 55.0),
		"AMMUNITION",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		MUTED
	)

	# Main ammunition number
	draw_string(
		hud_font,
		Vector2(12.0, 96.0),
		str(current_ammo),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		36,
		WHITE
	)

	# Maximum ammunition
	draw_string(
		hud_font,
		Vector2(105.0, 95.0),
		"/ " + str(maximum_ammo),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		16,
		MUTED
	)

	# Weapon status
	draw_string(
		hud_font,
		Vector2(panel_size.x - 90.0, 65.0),
		status_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		status_color
	)

	draw_string(
		hud_font,
		Vector2(panel_size.x - 90.0, 85.0),
		supply_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		status_color
	)

	# Segmented ammunition bar
	var bar_x: float = 13.0
	var bar_y: float = 110.0
	var bar_width: float = panel_size.x - 26.0
	var segments: int = 20
	var segment_gap: float = 3.0

	var segment_width: float = (
		bar_width - segment_gap * float(segments - 1)
	) / float(segments)

	var filled_segments: int = roundi(
		ratio * float(segments)
	)

	for i in range(segments):
		var segment_x: float = bar_x + (
			float(i) * (segment_width + segment_gap)
		)

		var segment_color: Color = EMPTY_BAR

		if i < filled_segments:
			segment_color = status_color

		draw_rect(
			Rect2(
				segment_x,
				bar_y,
				segment_width,
				5.0
			),
			segment_color
		)
