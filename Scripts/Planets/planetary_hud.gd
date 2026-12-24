
extends CanvasLayer

# GALACTIC FRONTIER - PLANETARY SPACEPORT
# MARKET / EQUIPMENT PROCUREMENT / SHIP CONFIGURATION


# ==================================================
# NODE REFERENCES
# ==================================================

@onready var main_panel: PanelContainer = $MainPanel


# ==================================================
# COLORS
# ==================================================

const BG: Color = Color("#080E16")
const PANEL: Color = Color("#101C29")
const PANEL_LIGHT: Color = Color("#162635")
const BORDER: Color = Color("#29465B")

const CYAN: Color = Color("#54DFFF")
const WHITE: Color = Color("#E1EDF5")
const MUTED: Color = Color("#8094A6")
const AMBER: Color = Color("#F4BD62")
const GREEN: Color = Color("#63DDAA")
const RED: Color = Color("#FF776F")


# ==================================================
# MARKET CONFIGURATION
# ==================================================

@export_group("Market")

@export var repair_cost: int = 500

@export var rocket_launcher_price: int = 3500
@export var rocket_pack_price: int = 500
@export var rockets_per_pack: int = 5

@export var machine_gun_ammo_price: int = 250


# ==================================================
# UI REFERENCES
# ==================================================

var status_label: Label = null
var credits_label: Label = null

var product_container: VBoxContainer = null
var ship_preview: TextureRect = null
var installed_container: VBoxContainer = null


# ==================================================
# MARKET STATE
# ==================================================

var current_category: String = "ENGINE SYSTEMS"
var current_player: Node2D = null


const CATEGORIES: Array[String] = [
	"ENGINE SYSTEMS",
	"WEAPON SYSTEMS",
	"POWER SYSTEMS",
	"TARGETING SYSTEMS",
	"SUPPLIES"
]


# ==================================================
# MARKET DATABASE
# ==================================================

const MARKET_ITEMS: Array[Dictionary] = [

	# ------------------------------------------
	# ENGINE SYSTEMS
	# ------------------------------------------

	{
		"id": "side_engines",
		"name": "TWIN SIDE ENGINES",
		"description": "Install two additional propulsion engines. Increases total thrust by 50%.",
		"price": 2500,
		"category": "ENGINE SYSTEMS",
		"type": "upgrade"
	},

	# ------------------------------------------
	# WEAPON SYSTEMS
	# ------------------------------------------

	{
		"id": "rocket_launcher",
		"name": "SINGLE ROCKET LAUNCHER",
		"description": "Install one rocket launcher on the right-side weapon mount.",
		"price": 3500,
		"category": "WEAPON SYSTEMS",
		"type": "rocket_launcher"
	},

	# ------------------------------------------
	# POWER SYSTEMS
	# ------------------------------------------

	{
		"id": "speed_boost",
		"name": "SPEED ENHANCEMENT",
		"description": "Unlock an enhanced ship speed system.",
		"price": 1800,
		"category": "POWER SYSTEMS",
		"type": "powerup"
	},

	{
		"id": "acceleration_boost",
		"name": "ACCELERATION ENHANCEMENT",
		"description": "Improve engine acceleration.",
		"price": 2000,
		"category": "POWER SYSTEMS",
		"type": "powerup"
	},

	{
		"id": "maneuverability_boost",
		"name": "MANEUVERABILITY SYSTEM",
		"description": "Improve ship rotation and handling.",
		"price": 2200,
		"category": "POWER SYSTEMS",
		"type": "powerup"
	},

	# ------------------------------------------
	# TARGETING SYSTEMS
	# ------------------------------------------

	{
		"id": "rocket_lock_on",
		"name": "ROCKET LOCK-ON SYSTEM",
		"description": "Unlock guided rocket targeting.",
		"price": 3000,
		"category": "TARGETING SYSTEMS",
		"type": "upgrade"
	},

	# ------------------------------------------
	# SUPPLIES
	# ------------------------------------------

	{
		"id": "ammunition",
		"name": "MACHINE GUN AMMUNITION",
		"description": "Purchase 100 additional rounds.",
		"price": 250,
		"category": "SUPPLIES",
		"type": "ammunition"
	},

	{
		"id": "rocket_pack",
		"name": "ROCKET AMMUNITION PACK",
		"description": "Purchase 5 additional rockets. Requires an installed launcher.",
		"price": 500,
		"category": "SUPPLIES",
		"type": "rocket_pack"
	},

	{
		"id": "repair_kits",
		"name": "SHIP REPAIR KIT",
		"description": "One emergency repair kit.",
		"price": 500,
		"category": "SUPPLIES",
		"type": "repair"
	}
]


# ==================================================
# READY
# ==================================================

func _ready() -> void:
	current_player = get_tree().get_first_node_in_group("player") as Node2D

	if not Economy.credits_changed.is_connected(_on_credits_changed):
		Economy.credits_changed.connect(_on_credits_changed)

	if not Economy.inventory_changed.is_connected(_on_market_inventory_changed):
		Economy.inventory_changed.connect(_on_market_inventory_changed)

	create_terminal()


# ==================================================
# UI CLEANUP
# ==================================================

func clear_interface() -> void:
	for child: Node in main_panel.get_children():
		main_panel.remove_child(child)
		child.queue_free()

	status_label = null
	credits_label = null
	product_container = null
	ship_preview = null
	installed_container = null


# ==================================================
# PANEL CONFIGURATION
# ==================================================

func configure_panel(width: float, height: float) -> void:
	clear_interface()

	var viewport_size: Vector2 = get_viewport().get_visible_rect().size

	var final_width: float = minf(
		width,
		maxf(viewport_size.x - 32.0, 200.0)
	)

	var final_height: float = minf(
		height,
		maxf(viewport_size.y - 32.0, 200.0)
	)

	main_panel.set_anchors_preset(Control.PRESET_CENTER)

	main_panel.offset_left = -final_width / 2.0
	main_panel.offset_right = final_width / 2.0

	main_panel.offset_top = -final_height / 2.0
	main_panel.offset_bottom = final_height / 2.0

	main_panel.custom_minimum_size = Vector2.ZERO

	var style: StyleBoxFlat = StyleBoxFlat.new()

	style.bg_color = BG
	style.border_color = BORDER

	style.set_border_width_all(1)
	style.set_corner_radius_all(4)

	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0

	main_panel.add_theme_stylebox_override("panel", style)


func configure_terminal_panel() -> void:
	clear_interface()

	var viewport_size: Vector2 = get_viewport().get_visible_rect().size

	var panel_width: float = minf(
		390.0,
		viewport_size.x * 0.38
	)

	main_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)

	main_panel.offset_left = 20.0
	main_panel.offset_right = 20.0 + panel_width

	main_panel.offset_top = 20.0
	main_panel.offset_bottom = viewport_size.y - 20.0

	main_panel.custom_minimum_size = Vector2.ZERO

	var style: StyleBoxFlat = StyleBoxFlat.new()

	style.bg_color = BG
	style.border_color = BORDER

	style.set_border_width_all(1)
	style.set_corner_radius_all(4)

	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0

	main_panel.add_theme_stylebox_override("panel", style)


# ==================================================
# UI ELEMENT HELPERS
# ==================================================

func create_label(
	text_value: String,
	font_size: int,
	color: Color
) -> Label:
	var label: Label = Label.new()

	label.text = text_value

	label.add_theme_font_size_override(
		"font_size",
		font_size
	)

	label.add_theme_color_override(
		"font_color",
		color
	)

	return label


func create_button(
	text_value: String,
	color: Color = CYAN,
	height: float = 46.0
) -> Button:
	var button: Button = Button.new()

	button.text = text_value

	button.custom_minimum_size = Vector2(0.0, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	button.add_theme_font_size_override("font_size", 12)

	button.add_theme_color_override("font_color", WHITE)
	button.add_theme_color_override("font_hover_color", color)
	button.add_theme_color_override("font_pressed_color", color)

	var normal: StyleBoxFlat = StyleBoxFlat.new()

	normal.bg_color = PANEL
	normal.border_color = BORDER

	normal.set_border_width_all(1)
	normal.set_corner_radius_all(3)

	var hover: StyleBoxFlat = StyleBoxFlat.new()

	hover.bg_color = PANEL_LIGHT
	hover.border_color = color

	hover.set_border_width_all(1)
	hover.set_corner_radius_all(3)

	var pressed: StyleBoxFlat = StyleBoxFlat.new()

	pressed.bg_color = Color("#20394B")
	pressed.border_color = color

	pressed.set_border_width_all(2)
	pressed.set_corner_radius_all(3)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)

	return button


func create_separator(parent: Control) -> void:
	var separator: HSeparator = HSeparator.new()

	separator.add_theme_color_override(
		"separator",
		BORDER
	)

	parent.add_child(separator)


func create_section_title(
	parent: Control,
	text_value: String
) -> void:
	parent.add_child(
		create_label(text_value, 11, CYAN)
	)


# ==================================================
# ECONOMY SIGNALS
# ==================================================

func _on_credits_changed(amount: int) -> void:
	if is_instance_valid(credits_label):
		credits_label.text = str(amount) + " CR"


func _on_market_inventory_changed() -> void:
	if is_instance_valid(installed_container):
		refresh_installed_systems()

	if is_instance_valid(product_container):
		refresh_products()


func set_status(message: String, color: Color) -> void:
	if is_instance_valid(status_label):
		status_label.text = message

		status_label.add_theme_color_override(
			"font_color",
			color
		)


# ==================================================
# LEFT-SIDE PLANET TERMINAL
# ==================================================

func create_terminal() -> void:
	configure_terminal_panel()

	var root: VBoxContainer = VBoxContainer.new()

	root.size_flags_vertical = Control.SIZE_EXPAND_FILL

	root.add_theme_constant_override(
		"separation",
		12
	)

	main_panel.add_child(root)

	root.add_child(
		create_label("GALACTIC FRONTIER", 22, CYAN)
	)

	root.add_child(
		create_label(
			"PLANETARY SPACEPORT // TERMINAL 01",
			9,
			MUTED
		)
	)

	create_separator(root)

	root.add_child(
		create_label(
			"●  SPACEPORT CONNECTION ESTABLISHED",
			10,
			GREEN
		)
	)

	root.add_child(
		create_label("AVAILABLE SERVICES", 10, MUTED)
	)

	var repair_button: Button = create_button(
		"01     REPAIR SHIP",
		GREEN,
		52.0
	)

	root.add_child(repair_button)

	repair_button.pressed.connect(
		_on_repair_pressed
	)

	var market_button: Button = create_button(
		"02     TRADING MARKET",
		CYAN,
		52.0
	)

	root.add_child(market_button)

	market_button.pressed.connect(
		create_market
	)

	var leave_button: Button = create_button(
		"03     LEAVE PLANET",
		RED,
		52.0
	)

	root.add_child(leave_button)

	leave_button.pressed.connect(
		_on_leave_pressed
	)

	var spacer: Control = Control.new()

	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL

	root.add_child(spacer)

	root.add_child(
		create_label(
			"SPACEPORT NETWORK // ONLINE",
			9,
			MUTED
		)
	)


# ==================================================
# MARKET SCREEN
# ==================================================

func create_market() -> void:
	configure_panel(1000.0, 620.0)

	if not is_instance_valid(current_player):
		current_player = get_tree().get_first_node_in_group("player") as Node2D

	var root: VBoxContainer = VBoxContainer.new()

	root.size_flags_vertical = Control.SIZE_EXPAND_FILL

	root.add_theme_constant_override(
		"separation",
		8
	)

	main_panel.add_child(root)

	# ------------------------------------------
	# HEADER
	# ------------------------------------------

	var header: HBoxContainer = HBoxContainer.new()

	root.add_child(header)

	var header_left: VBoxContainer = VBoxContainer.new()

	header_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	header.add_child(header_left)

	header_left.add_child(
		create_label(
			"GALACTIC COMMERCE NETWORK",
			19,
			CYAN
		)
	)

	header_left.add_child(
		create_label(
			"SHIP CONFIGURATION AND EQUIPMENT PROCUREMENT",
			9,
			MUTED
		)
	)

	var balance_box: PanelContainer = PanelContainer.new()

	var balance_style: StyleBoxFlat = StyleBoxFlat.new()

	balance_style.bg_color = PANEL_LIGHT
	balance_style.border_color = AMBER

	balance_style.set_border_width_all(1)
	balance_style.set_corner_radius_all(3)

	balance_style.content_margin_left = 10.0
	balance_style.content_margin_right = 10.0
	balance_style.content_margin_top = 6.0
	balance_style.content_margin_bottom = 6.0

	balance_box.add_theme_stylebox_override(
		"panel",
		balance_style
	)

	header.add_child(balance_box)

	credits_label = create_label(
		str(Economy.credits) + " CR",
		16,
		AMBER
	)

	balance_box.add_child(credits_label)

	create_separator(root)

	# ------------------------------------------
	# MAIN LAYOUT
	# ------------------------------------------

	var main_layout: HBoxContainer = HBoxContainer.new()

	main_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	main_layout.add_theme_constant_override(
		"separation",
		10
	)

	root.add_child(main_layout)

	# ==========================================
	# LEFT SIDE - CATALOG
	# ==========================================

	var market_side: VBoxContainer = VBoxContainer.new()

	market_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	market_side.size_flags_stretch_ratio = 1.15

	market_side.add_theme_constant_override(
		"separation",
		8
	)

	main_layout.add_child(market_side)

	create_section_title(
		market_side,
		"EQUIPMENT CATALOG"
	)

	var category_grid: GridContainer = GridContainer.new()

	category_grid.columns = 2

	category_grid.add_theme_constant_override(
		"h_separation",
		5
	)

	category_grid.add_theme_constant_override(
		"v_separation",
		5
	)

	market_side.add_child(category_grid)

	for category: String in CATEGORIES:
		var category_button: Button = create_button(
			category,
			CYAN,
			32.0
		)

		category_button.add_theme_font_size_override(
			"font_size",
			9
		)

		category_grid.add_child(category_button)

		category_button.pressed.connect(
			_on_category_selected.bind(category)
		)

	create_separator(market_side)

	var catalog_scroll: ScrollContainer = ScrollContainer.new()

	catalog_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	catalog_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	market_side.add_child(catalog_scroll)

	product_container = VBoxContainer.new()

	product_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	product_container.add_theme_constant_override(
		"separation",
		7
	)

	catalog_scroll.add_child(product_container)

	# ==========================================
	# RIGHT SIDE - SHIP CONFIGURATION
	# ==========================================

	var ship_side: VBoxContainer = VBoxContainer.new()

	ship_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ship_side.size_flags_stretch_ratio = 0.85

	ship_side.add_theme_constant_override(
		"separation",
		8
	)

	main_layout.add_child(ship_side)

	create_section_title(
		ship_side,
		"YOUR SHIP // CONFIGURATION"
	)

	var preview_panel: PanelContainer = PanelContainer.new()

	preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var preview_style: StyleBoxFlat = StyleBoxFlat.new()

	preview_style.bg_color = Color("#080F18")
	preview_style.border_color = BORDER

	preview_style.set_border_width_all(1)
	preview_style.set_corner_radius_all(3)

	preview_panel.add_theme_stylebox_override(
		"panel",
		preview_style
	)

	ship_side.add_child(preview_panel)

	var preview_layout: VBoxContainer = VBoxContainer.new()

	preview_panel.add_child(preview_layout)

	var preview_caption: Label = create_label(
		"PLAYER VESSEL // LIVE CONFIGURATION",
		9,
		MUTED
	)

	preview_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	preview_layout.add_child(preview_caption)

	ship_preview = TextureRect.new()

	ship_preview.custom_minimum_size = Vector2(0.0, 150.0)
	ship_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL

	ship_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ship_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	preview_layout.add_child(ship_preview)

	load_ship_preview()

	create_separator(ship_side)

	create_section_title(
		ship_side,
		"INSTALLED SYSTEMS"
	)

	installed_container = VBoxContainer.new()

	installed_container.add_theme_constant_override(
		"separation",
		5
	)

	ship_side.add_child(installed_container)

	refresh_installed_systems()

	create_separator(root)

	# ------------------------------------------
	# FOOTER
	# ------------------------------------------

	var footer: HBoxContainer = HBoxContainer.new()

	root.add_child(footer)

	status_label = create_label(
		"MARKET CONNECTION ESTABLISHED",
		9,
		GREEN
	)

	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	footer.add_child(status_label)

	var back_button: Button = create_button(
		"BACK",
		RED,
		34.0
	)

	back_button.custom_minimum_size.x = 130.0

	footer.add_child(back_button)

	back_button.pressed.connect(create_terminal)

	# ------------------------------------------
	# INITIAL PRODUCTS
	# ------------------------------------------

	current_category = "ENGINE SYSTEMS"

	refresh_products()


# ==================================================
# SHIP PREVIEW
# ==================================================

func load_ship_preview() -> void:
	if not is_instance_valid(ship_preview):
		return

	if not is_instance_valid(current_player):
		current_player = get_tree().get_first_node_in_group("player") as Node2D

	if not is_instance_valid(current_player):
		return

	var ship_body: Sprite2D = current_player.get_node_or_null(
		"ShipBody"
	) as Sprite2D

	if ship_body != null:
		ship_preview.texture = ship_body.texture


# ==================================================
# INSTALLED SYSTEMS
# ==================================================

func refresh_installed_systems() -> void:
	if not is_instance_valid(installed_container):
		return

	for child: Node in installed_container.get_children():
		child.queue_free()

	var systems: Array[Dictionary] = [
		{
			"id": "side_engines",
			"name": "TWIN SIDE ENGINES"
		},
		{
			"id": "rocket_launcher",
			"name": "ROCKET LAUNCHER"
		},
		{
			"id": "rocket_lock_on",
			"name": "ROCKET LOCK-ON"
		}
	]

	for system: Dictionary in systems:
		var system_id: String = str(system["id"])
		var installed: bool = false

		if system_id == "rocket_launcher":
			installed = Economy.has_rocket_launcher()
		else:
			installed = Economy.has_upgrade(system_id)

		var row: HBoxContainer = HBoxContainer.new()

		installed_container.add_child(row)

		row.add_child(
			create_label(
				"●",
				10,
				GREEN if installed else MUTED
			)
		)

		var name_label: Label = create_label(
			str(system["name"]),
			9,
			WHITE if installed else MUTED
		)

		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		row.add_child(name_label)

		row.add_child(
			create_label(
				"INSTALLED" if installed else "NOT OWNED",
				8,
				GREEN if installed else MUTED
			)
		)

	# ------------------------------------------
	# ROCKET AMMUNITION DISPLAY
	# ------------------------------------------

	if Economy.has_rocket_launcher():
		installed_container.add_child(
			create_label(
				"ROCKET AMMUNITION: %d / %d" % [
					Economy.rockets,
					Economy.maximum_rockets
				],
				9,
				AMBER
			)
		)

	# ------------------------------------------
	# POWERUPS
	# ------------------------------------------

	for powerup: String in Economy.purchased_powerups:
		installed_container.add_child(
			create_label(
				"●  " + powerup.to_upper(),
				9,
				GREEN
			)
		)


# ==================================================
# CATEGORY SELECTION
# ==================================================

func _on_category_selected(category: String) -> void:
	current_category = category
	refresh_products()


# ==================================================
# PRODUCT CATALOG
# ==================================================

func refresh_products() -> void:
	if not is_instance_valid(product_container):
		return

	for child: Node in product_container.get_children():
		child.queue_free()

	for item: Dictionary in MARKET_ITEMS:
		if str(item["category"]) == current_category:
			create_product_card(item)

	if product_container.get_child_count() == 0:
		product_container.add_child(
			create_label(
				"NO PRODUCTS AVAILABLE",
				11,
				MUTED
			)
		)


# ==================================================
# PRODUCT OWNERSHIP
# ==================================================

func is_item_owned(item: Dictionary) -> bool:
	var item_id: String = str(item["id"])
	var item_type: String = str(item["type"])

	if item_type == "rocket_launcher":
		return Economy.has_rocket_launcher()

	if item_type == "upgrade":
		return Economy.has_upgrade(item_id)

	if item_type == "powerup":
		return Economy.purchased_powerups.has(item_id)

	return false


# ==================================================
# PRODUCT CARD
# ==================================================

func create_product_card(item: Dictionary) -> void:
	var card: PanelContainer = PanelContainer.new()

	var style: StyleBoxFlat = StyleBoxFlat.new()

	style.bg_color = PANEL
	style.border_color = BORDER

	style.set_border_width_all(1)
	style.set_corner_radius_all(3)

	style.content_margin_left = 9.0
	style.content_margin_right = 9.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0

	card.add_theme_stylebox_override(
		"panel",
		style
	)

	product_container.add_child(card)

	var card_layout: VBoxContainer = VBoxContainer.new()

	card_layout.add_theme_constant_override(
		"separation",
		4
	)

	card.add_child(card_layout)

	# Product heading.
	var top: HBoxContainer = HBoxContainer.new()

	card_layout.add_child(top)

	var item_name: Label = create_label(
		str(item["name"]),
		11,
		WHITE
	)

	item_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	top.add_child(item_name)

	top.add_child(
		create_label(
			str(item["price"]) + " CR",
			10,
			AMBER
		)
	)

	# Description.
	var description: Label = create_label(
		str(item["description"]),
		9,
		MUTED
	)

	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	card_layout.add_child(description)

	# Purchase button.
	var purchase_button: Button = create_button(
		"PURCHASE EQUIPMENT",
		CYAN,
		32.0
	)

	card_layout.add_child(purchase_button)

	var item_id: String = str(item["id"])

	purchase_button.pressed.connect(
		_on_buy_pressed.bind(item_id)
	)

	# ------------------------------------------
	# OWNERSHIP STATE
	# ------------------------------------------

	if is_item_owned(item):
		purchase_button.text = "✓ ALREADY INSTALLED"
		purchase_button.disabled = true

		purchase_button.add_theme_color_override(
			"font_disabled_color",
			GREEN
		)

		return

	# ------------------------------------------
	# ROCKET PACK REQUIREMENTS
	# ------------------------------------------

	if item_id == "rocket_pack":
		if not Economy.has_rocket_launcher():
			purchase_button.text = "REQUIRES ROCKET LAUNCHER"
			purchase_button.disabled = true

		elif Economy.rockets + rockets_per_pack > Economy.maximum_rockets:
			purchase_button.text = "INSUFFICIENT STORAGE"
			purchase_button.disabled = true

		else:
			purchase_button.text = "PURCHASE 5 ROCKETS"

	# ------------------------------------------
	# LAUNCHER PURCHASE
	# ------------------------------------------

	elif item_id == "rocket_launcher":
		purchase_button.text = "INSTALL LAUNCHER"

	# ------------------------------------------
	# AMMUNITION
	# ------------------------------------------

	elif item_id == "ammunition":
		if Economy.ammunition >= Economy.maximum_ammunition:
			purchase_button.text = "AMMUNITION STORAGE FULL"
			purchase_button.disabled = true


# ==================================================
# PURCHASE HANDLING
# ==================================================

func _on_buy_pressed(item_id: String) -> void:
	var selected_item: Dictionary = {}

	for item: Dictionary in MARKET_ITEMS:
		if str(item["id"]) == item_id:
			selected_item = item
			break

	if selected_item.is_empty():
		return

	if is_item_owned(selected_item):
		set_status(
			"EQUIPMENT ALREADY OWNED",
			AMBER
		)
		return

	var price: int = int(selected_item["price"])
	var item_type: String = str(selected_item["type"])

	# ==================================================
	# ROCKET LAUNCHER PURCHASE
	# ==================================================

	if item_type == "rocket_launcher":
		if Economy.has_rocket_launcher():
			set_status(
				"ROCKET LAUNCHER ALREADY INSTALLED",
				AMBER
			)
			return

		if Economy.purchase_rocket_launcher():
			set_status(
				"ROCKET LAUNCHER PURCHASED",
				GREEN
			)

			return

		if Economy.credits < price:
			set_status(
				"INSUFFICIENT CREDITS",
				RED
			)
		else:
			set_status(
				"LAUNCHER PURCHASE FAILED",
				RED
			)

		return

	# ==================================================
	# ROCKET AMMUNITION PURCHASE
	# ==================================================

	if item_type == "rocket_pack":
		if not Economy.has_rocket_launcher():
			set_status(
				"PURCHASE A ROCKET LAUNCHER FIRST",
				RED
			)
			return

		if Economy.rockets + rockets_per_pack > Economy.maximum_rockets:
			set_status(
				"ROCKET STORAGE FULL",
				RED
			)
			return

		# The Economy purchase function uses the configured pack price.
		# Keep the two prices synchronized.
		if rocket_pack_price != Economy.ROCKET_PACK_PRICE:
			push_warning(
				"MARKET: Rocket pack price differs from Economy price."
			)

		if Economy.purchase_rocket_pack():
			set_status(
				"5 ROCKETS PURCHASED // AMMUNITION LOADED",
				GREEN
			)
			return

		if Economy.credits < Economy.ROCKET_PACK_PRICE:
			set_status(
				"INSUFFICIENT CREDITS",
				RED
			)
		else:
			set_status(
				"ROCKET PURCHASE FAILED",
				RED
			)

		return

	# ==================================================
	# EXISTING PURCHASES
	# ==================================================

	if item_type == "ammunition":
		if Economy.ammunition >= Economy.maximum_ammunition:
			set_status(
				"AMMUNITION STORAGE FULL",
				RED
			)
			return

	if not Economy.try_spend_credits(price):
		set_status(
			"INSUFFICIENT CREDITS",
			RED
		)
		return

	match item_type:

		"upgrade":
			Economy.unlock_upgrade(item_id)

		"powerup":
			Economy.add_powerup(item_id)

		"ammunition":
			var added: int = Economy.add_ammunition(100)

			if added <= 0:
				Economy.add_credits(price)

				set_status(
					"PURCHASE FAILED",
					RED
				)
				return

		"repair":
			Economy.add_repair_kits(1)

	set_status(
		"TRANSACTION COMPLETE // ITEM ACQUIRED",
		GREEN
	)


# ==================================================
# SHIP REPAIR
# ==================================================

func _on_repair_pressed() -> void:
	if not is_instance_valid(current_player):
		current_player = get_tree().get_first_node_in_group("player") as Node2D

	if not is_instance_valid(current_player):
		set_status(
			"PLAYER SHIP NOT FOUND",
			RED
		)
		return

	if not current_player.has_method("repair_ship"):
		set_status(
			"SHIP REPAIR SYSTEM UNAVAILABLE",
			RED
		)
		return

	var current_health: float = float(
		current_player.get("current_health")
	)

	var maximum_health: float = float(
		current_player.get("maximum_health")
	)

	if current_health >= maximum_health:
		set_status(
			"SHIP ALREADY AT FULL INTEGRITY",
			GREEN
		)
		return

	if not Economy.try_spend_credits(repair_cost):
		set_status(
			"INSUFFICIENT CREDITS",
			RED
		)
		return

	var missing_health: float = maximum_health - current_health

	current_player.call(
		"repair_ship",
		missing_health
	)

	set_status(
		"SHIP REPAIRED // HULL INTEGRITY RESTORED",
		GREEN
	)


# ==================================================
# LEAVE PLANET
# ==================================================

func _on_leave_pressed() -> void:
	var planetary_system: Node = get_parent()

	if planetary_system.has_method("leave_planet"):
		planetary_system.call("leave_planet")
