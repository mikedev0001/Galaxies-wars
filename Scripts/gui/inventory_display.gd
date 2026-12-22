
extends Control

# GALACTIC FRONTIER - SHIP INVENTORY

const CYAN: Color = Color("#54D9EC")
const WHITE: Color = Color("#E7F8FC")
const MUTED: Color = Color("#8299A5")
const PANEL: Color = Color("#09131B")
const BORDER: Color = Color("#31505E")
const SLOT: Color = Color("#10212C")
const SELECTED: Color = Color("#173746")

enum InventoryTab {
	ITEMS,
	POWERUPS,
	UPGRADES
}

var active_tab: InventoryTab = InventoryTab.ITEMS
var inventory_open: bool = false

var credits: int = 0
var ammunition: int = 0
var repair_kits: int = 0

var mouse_position: Vector2 = Vector2.ZERO

var hud_font: Font = ThemeDB.fallback_font

var close_rect: Rect2
var items_rect: Rect2
var powerups_rect: Rect2
var upgrades_rect: Rect2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	visible = false

	Economy.credits_changed.connect(_on_credits_changed)
	Economy.ammunition_changed.connect(_on_ammunition_changed)
	Economy.repair_kits_changed.connect(_on_repair_kits_changed)

	credits = Economy.credits
	ammunition = Economy.ammunition
	repair_kits = Economy.repair_kits


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_inventory"):
		inventory_open = not inventory_open
		visible = inventory_open

		if inventory_open:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

		queue_redraw()
		get_viewport().set_input_as_handled()


func _on_credits_changed(amount: int) -> void:
	credits = amount
	queue_redraw()


func _on_ammunition_changed(amount: int) -> void:
	ammunition = amount
	queue_redraw()


func _on_repair_kits_changed(amount: int) -> void:
	repair_kits = amount
	queue_redraw()


func _draw() -> void:
	if not inventory_open:
		return

	var screen_size: Vector2 = size

	# Dark overlay
	draw_rect(
		Rect2(Vector2.ZERO, screen_size),
		Color(0.0, 0.02, 0.05, 0.82)
	)

	# Main window
	var window_size: Vector2 = Vector2(760.0, 500.0)
	var window_position: Vector2 = (screen_size - window_size) / 2.0

	draw_rect(
		Rect2(window_position, window_size),
		PANEL
	)

	draw_rect(
		Rect2(window_position, window_size),
		BORDER,
		false,
		1.5
	)

	# Top accent
	draw_rect(
		Rect2(window_position, Vector2(120.0, 3.0)),
		CYAN
	)

	draw_header(window_position)
	draw_tabs(window_position)
	draw_content(window_position)


func draw_header(position: Vector2) -> void:
	draw_string(
		hud_font,
		position + Vector2(25.0, 43.0),
		"SHIP INVENTORY",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		23,
		WHITE
	)

	draw_string(
		hud_font,
		position + Vector2(25.0, 65.0),
		"GALACTIC FRONTIER // CARGO MANAGEMENT",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		MUTED
	)

	draw_string(
		hud_font,
		position + Vector2(500.0, 37.0),
		"CREDITS",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		MUTED
	)

	draw_string(
		hud_font,
		position + Vector2(500.0, 62.0),
		format_credits(credits) + " CR",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		19,
		CYAN
	)

	close_rect = Rect2(
		position + Vector2(705.0, 15.0),
		Vector2(35.0, 35.0)
	)

	draw_rect(close_rect, SLOT)
	draw_rect(close_rect, BORDER, false, 1.0)

	draw_string(
		hud_font,
		close_rect.position + Vector2(12.0, 24.0),
		"X",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		16,
		WHITE
	)

	draw_line(
		position + Vector2(20.0, 85.0),
		position + Vector2(740.0, 85.0),
		BORDER,
		1.0
	)


func draw_tabs(position: Vector2) -> void:
	var tab_y: float = position.y + 105.0

	items_rect = Rect2(
		position + Vector2(25.0, 105.0),
		Vector2(150.0, 40.0)
	)

	powerups_rect = Rect2(
		position + Vector2(185.0, 105.0),
		Vector2(150.0, 40.0)
	)

	upgrades_rect = Rect2(
		position + Vector2(345.0, 105.0),
		Vector2(150.0, 40.0)
	)

	draw_tab(items_rect, "ITEMS", InventoryTab.ITEMS)
	draw_tab(powerups_rect, "POWERUPS", InventoryTab.POWERUPS)
	draw_tab(upgrades_rect, "UPGRADES", InventoryTab.UPGRADES)


func draw_tab(rect: Rect2, label_text: String, tab: InventoryTab) -> void:
	var selected: bool = active_tab == tab

	draw_rect(
		rect,
		SELECTED if selected else SLOT
	)

	draw_rect(
		rect,
		CYAN if selected else BORDER,
		false,
		1.0
	)

	draw_string(
		hud_font,
		rect.position + Vector2(15.0, 26.0),
		label_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		CYAN if selected else MUTED
	)


func draw_content(position: Vector2) -> void:
	var content_rect: Rect2 = Rect2(
		position + Vector2(25.0, 165.0),
		Vector2(710.0, 300.0)
	)

	draw_rect(content_rect, Color("#0B1822"))
	draw_rect(content_rect, BORDER, false, 1.0)

	match active_tab:
		InventoryTab.ITEMS:
			draw_items(content_rect)

		InventoryTab.POWERUPS:
			draw_empty_tab(content_rect, "POWERUPS")

		InventoryTab.UPGRADES:
			draw_upgrades(content_rect)


func draw_items(rect: Rect2) -> void:
	draw_string(
		hud_font,
		rect.position + Vector2(20.0, 30.0),
		"AVAILABLE SUPPLIES",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		CYAN
	)

	draw_item_slot(
		rect.position + Vector2(20.0, 50.0),
		"AMMUNITION",
		"Machine gun ammunition supply",
		str(ammunition)
	)

	draw_item_slot(
		rect.position + Vector2(20.0, 145.0),
		"REPAIR KITS",
		"Ship repair equipment",
		str(repair_kits)
	)


func draw_item_slot(
	position: Vector2,
	item_name: String,
	description: String,
	quantity: String
) -> void:
	var slot_rect: Rect2 = Rect2(position, Vector2(665.0, 75.0))

	draw_rect(slot_rect, SLOT)
	draw_rect(slot_rect, BORDER, false, 1.0)

	draw_rect(
		Rect2(position + Vector2(12.0, 12.0), Vector2(48.0, 48.0)),
		SELECTED
	)

	draw_string(
		hud_font,
		position + Vector2(75.0, 30.0),
		item_name,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		14,
		WHITE
	)

	draw_string(
		hud_font,
		position + Vector2(75.0, 51.0),
		description,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		MUTED
	)

	draw_string(
		hud_font,
		position + Vector2(590.0, 43.0),
		"X " + quantity,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		16,
		CYAN
	)


func draw_empty_tab(rect: Rect2, tab_name: String) -> void:
	draw_string(
		hud_font,
		rect.position + Vector2(20.0, 35.0),
		tab_name + " INVENTORY",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		14,
		CYAN
	)

	draw_string(
		hud_font,
		rect.position + Vector2(20.0, 75.0),
		"NO " + tab_name + " AVAILABLE",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		MUTED
	)


func draw_upgrades(rect: Rect2) -> void:
	draw_string(
		hud_font,
		rect.position + Vector2(20.0, 35.0),
		"UNLOCKED SHIP UPGRADES",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		14,
		CYAN
	)

	if Economy.unlocked_upgrades.is_empty():
		draw_string(
			hud_font,
			rect.position + Vector2(20.0, 75.0),
			"NO SHIP UPGRADES UNLOCKED",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			12,
			MUTED
		)
		return

	var index: int = 0

	for upgrade_id in Economy.unlocked_upgrades:
		draw_string(
			hud_font,
			rect.position + Vector2(20.0, 75.0 + index * 30.0),
			upgrade_id,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			13,
			WHITE
		)

		index += 1


func format_credits(amount: int) -> String:
	return "%s" % [amount]


func _gui_input(event: InputEvent) -> void:
	if not inventory_open:
		return

	if event is InputEventMouseMotion:
		mouse_position = event.position

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var window_size: Vector2 = Vector2(760.0, 500.0)
			var window_position: Vector2 = (size - window_size) / 2.0

			if close_rect.has_point(event.position):
				close_inventory()
			elif items_rect.has_point(event.position):
				active_tab = InventoryTab.ITEMS
			elif powerups_rect.has_point(event.position):
				active_tab = InventoryTab.POWERUPS
			elif upgrades_rect.has_point(event.position):
				active_tab = InventoryTab.UPGRADES

			queue_redraw()


func close_inventory() -> void:
	inventory_open = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
