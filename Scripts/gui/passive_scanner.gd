
extends Node2D

signal contacts_updated(contacts: Array[Dictionary])

@export_group("Scanner")
@export var detection_radius: float = 5000.0
@export var scan_interval: float = 0.25

var ship: Node2D = null
var detected_contacts: Dictionary = {}
var scan_timer: float = 0.0


func _ready() -> void:
	# DetectionSystem -> ExplorationHUD -> PlayerShip
	var parent_node: Node = get_parent().get_parent()

	if parent_node is Node2D:
		ship = parent_node as Node2D
		print("RADAR: Connected to ", ship.name)
	else:
		push_error("RADAR: Could not find PlayerShip.")


func _process(delta: float) -> void:
	if not is_instance_valid(ship):
		return

	scan_timer += delta

	if scan_timer >= scan_interval:
		scan_timer = 0.0
		update_detection()


func update_detection() -> void:
	if not is_instance_valid(ship):
		return

	var current_contacts: Dictionary = {}

	var target_groups: Array[String] = [
		"exploration_objects",
		"enemy_motherships",
		"interception_ships",
		"crimson_fighters"
	]

	for group_name: String in target_groups:
		var targets: Array[Node] = get_tree().get_nodes_in_group(group_name)

		for target_node: Node in targets:
			if not is_instance_valid(target_node):
				continue

			if not target_node is Node2D:
				continue

			var target: Node2D = target_node as Node2D

			if target == ship:
				continue

			var distance: float = ship.global_position.distance_to(
				target.global_position
			)

			if distance > detection_radius:
				continue

			var contact_type: String = "asteroid"

			if target.is_in_group("enemy_motherships"):
				contact_type = "mothership"
			elif target.is_in_group("crimson_fighters"):
				contact_type = "fighter"
			elif target.is_in_group("interception_ships"):
				contact_type = "interceptor"

			var target_id: int = target.get_instance_id()

			current_contacts[target_id] = {
				"target": target,
				"distance": distance,
				"position": target.global_position,
				"type": contact_type
			}

	detected_contacts = current_contacts

	var contact_array: Array[Dictionary] = []

	for contact: Dictionary in detected_contacts.values():
		contact_array.append(contact)

	contacts_updated.emit(contact_array)


func get_detected_contacts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []

	for contact: Dictionary in detected_contacts.values():
		var target: Variant = contact.get("target")

		if is_instance_valid(target):
			result.append(contact)

	return result
