
extends CanvasLayer

# GALACTIC FRONTIER - PLANETARY INTERFACE

@onready var main_panel: PanelContainer = $MainPanel

var content: VBoxContainer
var status_label: Label


func _ready() -> void:
    create_interface()


func create_interface() -> void:
    content = VBoxContainer.new()
    content.add_theme_constant_override("separation", 12)

    main_panel.add_child(content)
    main_panel.custom_minimum_size = Vector2(360.0, 0.0)

    var title: Label = Label.new()
    title.text = "PLANETARY TERMINAL"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override(
        "font_color",
        Color(0.35, 0.85, 1.0)
    )
    content.add_child(title)

    var subtitle: Label = Label.new()
    subtitle.text = "SPACEPORT SERVICES"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 11)
    subtitle.add_theme_color_override(
        "font_color",
        Color(0.55, 0.6, 0.7)
    )
    content.add_child(subtitle)

    var separator: HSeparator = HSeparator.new()
    content.add_child(separator)

    create_menu_button("TRADING MARKET", "market")
    create_menu_button("CREW MANAGEMENT", "crew")
    create_menu_button("SHIP SERVICES", "services")
    create_menu_button("PLANET INFORMATION", "information")

    status_label = Label.new()
    status_label.text = "SPACEPORT CONNECTION ESTABLISHED"
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_font_size_override("font_size", 11)
    status_label.add_theme_color_override(
        "font_color",
        Color(0.4, 0.8, 0.65)
    )
    content.add_child(status_label)

    var separator_two: HSeparator = HSeparator.new()
    content.add_child(separator_two)

    var leave_button: Button = Button.new()
    leave_button.text = "LEAVE PLANET"
    leave_button.custom_minimum_size = Vector2(0.0, 48.0)

    leave_button.add_theme_color_override(
        "font_color",
        Color(1.0, 0.65, 0.45)
    )

    content.add_child(leave_button)
    leave_button.pressed.connect(_on_leave_pressed)


func create_menu_button(
    button_text: String,
    menu_id: String
) -> void:

    var button: Button = Button.new()
    button.text = button_text
    button.custom_minimum_size = Vector2(0.0, 44.0)

    content.add_child(button)
    button.pressed.connect(_on_service_pressed.bind(menu_id))


func _on_service_pressed(menu_id: String) -> void:
    match menu_id:
        "market":
            status_label.text = "TRADING MARKET SELECTED"

        "crew":
            status_label.text = "CREW MANAGEMENT SELECTED"

        "services":
            status_label.text = "SHIP SERVICES SELECTED"

        "information":
            status_label.text = "PLANET INFORMATION SELECTED"


func _on_leave_pressed() -> void:
    var planetary_system: Node = get_parent()

    if planetary_system.has_method("leave_planet"):
        planetary_system.call("leave_planet")
