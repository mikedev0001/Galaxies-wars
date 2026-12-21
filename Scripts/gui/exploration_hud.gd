
extends CanvasLayer

@onready var detection_system: Node2D = $DetectionSystem

@onready var scanner_status: Label = (
	$MainPanel/Margin/Content/Header/ScannerStatus
)

@onready var radar: Control = (
	$MainPanel/Margin/Content/RadarContainer/Radar
)

@onready var contact_title: Label = (
	$MainPanel/Margin/Content/ContactTitle
)

@onready var contact_list: VBoxContainer = (
	$MainPanel/Margin/Content/ContactList
)

@onready var footer: Label = (
	$MainPanel/Margin/Content/Footer
)


func _ready() -> void:
	# Hide the contact list completely.
	contact_title.hide()
	contact_list.hide()

	# Radar connection.
	radar.set_scanner(detection_system)

	scanner_status.text = "● ACTIVE"
	footer.text = "PASSIVE RADAR // ONLINE"


func _process(_delta: float) -> void:
	if not is_instance_valid(detection_system):
		scanner_status.text = "● OFFLINE"
		footer.text = "PASSIVE RADAR // OFFLINE"
		return

	scanner_status.text = "● ACTIVE"

	var contacts: Array[Dictionary] = (
		detection_system.get_detected_contacts()
	)

	footer.text = "PASSIVE RADAR // CONTACTS: %02d" % contacts.size()
