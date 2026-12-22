
extends CanvasLayer

# GALACTIC FRONTIER
# PLANETARY SPACEPORT TERMINAL

@onready var main_panel: PanelContainer = $MainPanel

var content: VBoxContainer
var status_label: Label
var credits_label: Label

const CYAN: Color = Color("#54DFFF")
const CYAN_DIM: Color = Color("#287C99")
const AMBER: Color = Color("#FFBD59")
const WHITE: Color = Color("#DCEAF2")
const MUTED: Color = Color("#8295A5")
const PANEL: Color = Color("#101923")
const PANEL_LIGHT: Color = Color("#172632")
const GREEN: Color = Color("#64DDAA")
const RED: Color = Color("#FF806F")

const MARKET_ITEMS: Array[Dictionary] = [
	{
		"id": "side_engines",
		"name": "TWIN SIDE ENGINES",
		"description": "Install two additional propulsion engines.",
		"price": 2500,
		"category": "ENGINE SYSTEMS",
		"type": "upgrade"
	},
	{
		"id": "rocket_launchers",
		"name": "DUAL ROCKET LAUNCHERS",
		"description": "Install left and right rocket launchers.",
		"price": 3500,
		"category": "WEAPON SYSTEMS",
		"type": "upgrade"
	},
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
	{
		"id": "rocket_lock_on",
		"name": "ROCKET LOCK-ON SYSTEM",
		"description": "Unlock guided rocket targeting.",
		"price": 3000,
		"category": "TARGETING SYSTEMS",
		"type": "upgrade"
	},
	{
		"id": "ammunition",
		"name": "MACHINE GUN AMMUNITION",
		"description": "Additional 100 machine-gun rounds.",
		"price": 250,
		"category": "SUPPLIES",
		"type": "ammunition"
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


func _ready() -> void:
	create_terminal()


# --------------------------------------------------
# UI HELPERS
# --------------------------------------------------

func make_label(
	text_value: String,
	font_size: int,
	color: Color
) -> Label:
	var label: Label = Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func make_panel_style(
	background: Color,
	border_color: Color,
	border_width: int = 1
) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()

	style.bg_color = background
	style.border_color = border_color
	style.set_border_width_all(border_width)

	style.set_corner_radius_all(5)

	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0

	return style


func make_button(
	button_text: String,
	accent: Color = CYAN
) -> Button:
	var button: Button = Button.new()

	button.text = button_text
	button.custom_minimum_size = Vector2(0.0, 42.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", WHITE)
	button.add_theme_color_override("font_hover_color", accent)
	button.add_theme_color_override("font_pressed_color", accent)
	button.add_theme_color_override("font_disabled_color", MUTED)

	var normal: StyleBoxFlat = make_panel_style(PANEL_LIGHT, CYAN_DIM)
	var hover: StyleBoxFlat = make_panel_style(Color("#203746"), accent, 1)
	var pressed: StyleBoxFlat = make_panel_style(Color("#294656"), accent, 2)
	var disabled: StyleBoxFlat = make_panel_style(Color("#111820"), Color("#263540"))

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)

	return button


func clear_interface() -> void:
	for child: Node in main_panel.get_children():
		main_panel.remove_child(child)
		child.queue_free()


func setup_content(width: float) -> void:
	clear_interface()

	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)

	main_panel.add_child(content)
	main_panel.custom_minimum_size = Vector2(width, 0.0)

	main_panel.add_theme_stylebox_override(
		"panel",
		make_panel_style(PANEL, CYAN_DIM, 1)
	)


func create_header(title_text: String, subtitle_text: String) -> void:
	var header: VBoxContainer = VBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	content.add_child(header)

	var title: Label = make_label(title_text, 22, CYAN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(title)

	var subtitle: Label = make_label(subtitle_text, 10, MUTED)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(subtitle)

	var separator: HSeparator = HSeparator.new()
	content.add_child(separator)


func create_footer(message: String, color: Color = GREEN) -> void:
	status_label = make_label(message, 10, color)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(status_label)


func create_back_button(button_text: String, callback: Callable) -> void:
	var button: Button = make_button(button_text, CYAN)
	content.add_child(button)
	button.pressed.connect(callback)


# --------------------------------------------------
# MAIN TERMINAL
# --------------------------------------------------

func create_terminal() -> void:
	setup_content(390.0)

	create_header(
		"PLANETARY TERMINAL",
		"SPACEPORT NETWORK  //  LOCAL ACCESS"
	)

	var connection: HBoxContainer = HBoxContainer.new()
	content.add_child(connection)

	var indicator: Label = make_label("●", 12, GREEN)
	connection.add_child(indicator)

	var connection_text: Label = make_label(
		"CONNECTION ESTABLISHED",
		10,
		GREEN
	)
	connection_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	connection.add_child(connection_text)

	var version: Label = make_label("STATION 01", 10, MUTED)
	connection.add_child(version)

	content.add_child(HSeparator.new())

	var services_title: Label = make_label("AVAILABLE SERVICES", 11, MUTED)
	content.add_child(services_title)

	create_service_button("01   TRADING MARKET", "market")
	create_service_button("02   CREW MANAGEMENT", "crew")
	create_service_button("03   SHIP SERVICES", "services")
	create_service_button("04   PLANET INFORMATION", "information")

	content.add_child(HSeparator.new())

	create_footer(
		"SPACEPORT SYSTEMS OPERATIONAL",
		GREEN
	)

	var leave_button: Button = make_button("LEAVE PLANET", RED)
	leave_button.add_theme_color_override("font_color", RED)
	content.add_child(leave_button)
	leave_button.pressed.connect(_on_leave_pressed)


func create_service_button(
	button_text: String,
	menu_id: String
) -> void:
	var button: Button = make_button(button_text)
	content.add_child(button)
	button.pressed.connect(_on_service_pressed.bind(menu_id))


func _on_service_pressed(menu_id: String) -> void:
	match menu_id:
		"market":
			create_market()

		"crew":
			create_placeholder("CREW MANAGEMENT", "CREW DATABASE IS CURRENTLY UNAVAILABLE")

		"services":
			create_placeholder("SHIP SERVICES", "SHIP SERVICE NETWORK IS CURRENTLY UNAVAILABLE")

		"information":
			create_placeholder("PLANET INFORMATION", "PLANETARY DATABASE IS CURRENTLY UNAVAILABLE")


# --------------------------------------------------
# MARKET
# --------------------------------------------------

func create_market() -> void:
	setup_content(570.0)

	create_header(
		"TRADING NETWORK",
		"GALACTIC COMMERCE AUTHORITY  //  MARKET TERMINAL"
	)

	var balance_panel: PanelContainer = PanelContainer.new()
	balance_panel.add_theme_stylebox_override(
		"panel",
		make_panel_style(Color("#18232B"), Color("#81612D"))
	)
	content.add_child(balance_panel)

	var balance_row: HBoxContainer = HBoxContainer.new()
	balance_panel.add_child(balance_row)

	var balance_title: Label = make_label("AVAILABLE CREDITS", 11, MUTED)
	balance_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	balance_row.add_child(balance_title)

	credits_label = make_label("", 17, AMBER)
	balance_row.add_child(credits_label)

	content.add_child(HSeparator.new())

	var catalog_label: Label = make_label("PRODUCT CATALOG", 11, CYAN)
	content.add_child(catalog_label)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 400.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)

	var item_list: VBoxContainer = VBoxContainer.new()
	item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_list.add_theme_constant_override("separation", 10)
	scroll.add_child(item_list)

	var current_category: String = ""

	for item: Dictionary in MARKET_ITEMS:
		var category: String = str(item["category"])

		if category != current_category:
			current_category = category
			create_category_header(item_list, category)

		create_market_item(item, item_list)

	content.add_child(HSeparator.new())

	create_footer("SELECT A PRODUCT TO VIEW ITS PURCHASE STATUS")

	var back_button: Button = make_button("←  BACK TO SPACEPORT")
	content.add_child(back_button)
	back_button.pressed.connect(create_terminal)

	refresh_market()


func create_category_header(
	parent: VBoxContainer,
	category: String
) -> void:
	var category_row: HBoxContainer = HBoxContainer.new()
	parent.add_child(category_row)

	var category_label: Label = make_label(category, 11, CYAN)
	category_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	category_row.add_child(category_label)

	var category_line: Label = make_label("━━━━━━━━", 9, CYAN_DIM)
	category_row.add_child(category_line)


func create_market_item(
	item: Dictionary,
	parent: VBoxContainer
) -> void:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		make_panel_style(PANEL_LIGHT, Color("#2C4656"))
	)
	parent.add_child(card)

	var card_content: VBoxContainer = VBoxContainer.new()
	card_content.add_theme_constant_override("separation", 5)
	card.add_child(card_content)

	var top_row: HBoxContainer = HBoxContainer.new()
	card_content.add_child(top_row)

	var name_label: Label = make_label(
		str(item["name"]),
		13,
		WHITE
	)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(name_label)

	var price_label: Label = make_label(
		str(item["price"]) + " CR",
		12,
		AMBER
	)
	top_row.add_child(price_label)

	var description: Label = make_label(
		str(item["description"]),
		11,
		MUTED
	)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_content.add_child(description)

	var buy_button: Button = make_button("PURCHASE")
	card_content.add_child(buy_button)

	var item_id: String = str(item["id"])
	buy_button.pressed.connect(_on_buy_pressed.bind(item_id))

	if is_item_owned(item):
		buy_button.text = "✓  INSTALLED / PURCHASED"
		buy_button.disabled = true
		buy_button.add_theme_color_override("font_color", GREEN)
	else:
		buy_button.text = "PURCHASE  //  " + str(item["price"]) + " CR"


# --------------------------------------------------
# PURCHASE SYSTEM
# --------------------------------------------------

func is_item_owned(item: Dictionary) -> bool:
	var item_id: String = str(item["id"])
	var item_type: String = str(item["type"])

	if item_type == "upgrade":
		return Economy.has_upgrade(item_id)

	if item_type == "powerup":
		return Economy.purchased_powerups.has(item_id)

	return false


func _on_buy_pressed(item_id: String) -> void:
	var selected_item: Dictionary = {}

	for item: Dictionary in MARKET_ITEMS:
		if str(item["id"]) == item_id:
			selected_item = item
			break

	if selected_item.is_empty():
		return

	if is_item_owned(selected_item):
		set_market_status("ITEM ALREADY PURCHASED", AMBER)
		return

	var price: int = int(selected_item["price"])
	var item_type: String = str(selected_item["type"])

	if item_type == "ammunition":
		if Economy.ammunition >= Economy.maximum_ammunition:
			set_market_status("AMMUNITION STORAGE FULL", RED)
			return

	if not Economy.try_spend_credits(price):
		set_market_status("INSUFFICIENT CREDITS", RED)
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
				set_market_status("PURCHASE FAILED", RED)
				return

		"repair":
			Economy.add_repair_kits(1)

	set_market_status(
		"TRANSACTION COMPLETE  //  ITEM ACQUIRED",
		GREEN
	)

	refresh_market()


func refresh_market() -> void:
	if is_instance_valid(credits_label):
		credits_label.text = str(Economy.credits) + " CR"

	for child: Node in content.get_children():
		if child is ScrollContainer:
			var scroll: ScrollContainer = child

			for scroll_child: Node in scroll.get_children():
				scroll.remove_child(scroll_child)
				scroll_child.queue_free()

			var item_list: VBoxContainer = VBoxContainer.new()
			item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item_list.add_theme_constant_override("separation", 10)
			scroll.add_child(item_list)

			var current_category: String = ""

			for item: Dictionary in MARKET_ITEMS:
				var category: String = str(item["category"])

				if category != current_category:
					current_category = category
					create_category_header(item_list, category)

				create_market_item(item, item_list)

			break


func set_market_status(message: String, color: Color) -> void:
	if is_instance_valid(status_label):
		status_label.text = message
		status_label.add_theme_color_override("font_color", color)


# --------------------------------------------------
# OTHER TERMINAL SCREENS
# --------------------------------------------------

func create_placeholder(
	title_text: String,
	message: String
) -> void:
	setup_content(420.0)

	create_header(
		title_text,
		"SPACEPORT NETWORK  //  SERVICE MODULE"
	)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 60.0)
	content.add_child(spacer)

	var message_label: Label = make_label(message, 12, MUTED)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(message_label)

	var spacer_two: Control = Control.new()
	spacer_two.custom_minimum_size = Vector2(0.0, 60.0)
	content.add_child(spacer_two)

	create_footer("MODULE NOT AVAILABLE", AMBER)

	create_back_button("←  BACK TO SPACEPORT", create_terminal)


# --------------------------------------------------
# LEAVE PLANET
# --------------------------------------------------

func _on_leave_pressed() -> void:
	var planetary_system: Node = get_parent()

	if planetary_system.has_method("leave_planet"):
		planetary_system.call("leave_planet")
