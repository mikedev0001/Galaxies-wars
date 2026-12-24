
extends Node

# GALACTIC FRONTIER - EXPLORATION DATABASE

signal discoveries_changed
signal waypoints_changed

const SAVE_PATH: String = "user://galaxy_exploration.json"

var discovered_planets: Dictionary = {}
var waypoints: Dictionary = {}
var next_waypoint_number: int = 1


func _ready() -> void:
	load_discoveries()


# =========================================================
# PLANET DISCOVERY
# =========================================================

func discover_planet(
	planet_id: String,
	planet_name: String,
	planet_class: String,
	galaxy_position: Vector2
) -> void:
	if planet_id.is_empty():
		push_warning("Cannot discover a planet without a Planet ID.")
		return

	# Never overwrite an existing discovery record.
	if discovered_planets.has(planet_id):
		return

	var record: Dictionary = {
		"id": planet_id,
		"name": planet_name,
		"class": planet_class,
		"x": galaxy_position.x,
		"y": galaxy_position.y
	}

	discovered_planets[planet_id] = record

	save_discoveries()
	discoveries_changed.emit()

	print("NEW PLANET DISCOVERED: ", planet_name)


func is_planet_discovered(planet_id: String) -> bool:
	return discovered_planets.has(planet_id)


func get_discovered_planets() -> Array[Dictionary]:
	var result: Array[Dictionary] = []

	for planet_id: Variant in discovered_planets.keys():
		var record: Dictionary = discovered_planets[planet_id]
		result.append(record)

	return result


# =========================================================
# WAYPOINTS
# =========================================================

func create_waypoint(waypoint_name: String, position: Vector2) -> Dictionary:
	var final_name: String = waypoint_name.strip_edges()

	if final_name.is_empty():
		final_name = "Waypoint %02d" % next_waypoint_number

	var waypoint_id: String = "waypoint_" + str(next_waypoint_number)

	while waypoints.has(waypoint_id):
		next_waypoint_number += 1
		waypoint_id = "waypoint_" + str(next_waypoint_number)

	var record: Dictionary = {
		"id": waypoint_id,
		"name": final_name,
		"x": position.x,
		"y": position.y
	}

	waypoints[waypoint_id] = record
	next_waypoint_number += 1

	save_discoveries()
	waypoints_changed.emit()

	return record


func delete_waypoint(waypoint_id: String) -> void:
	if not waypoints.has(waypoint_id):
		return

	waypoints.erase(waypoint_id)

	save_discoveries()
	waypoints_changed.emit()


func rename_waypoint(waypoint_id: String, new_name: String) -> void:
	if not waypoints.has(waypoint_id):
		return

	var final_name: String = new_name.strip_edges()

	if final_name.is_empty():
		return

	var record: Dictionary = waypoints[waypoint_id]
	record["name"] = final_name
	waypoints[waypoint_id] = record

	save_discoveries()
	waypoints_changed.emit()


func get_waypoints() -> Array[Dictionary]:
	var result: Array[Dictionary] = []

	for waypoint_id: Variant in waypoints.keys():
		var record: Dictionary = waypoints[waypoint_id]
		result.append(record)

	return result


# =========================================================
# SAVE
# =========================================================

func save_discoveries() -> void:
	var save_data: Dictionary = {
		"planets": discovered_planets,
		"waypoints": waypoints,
		"next_waypoint_number": next_waypoint_number
	}

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)

	if file == null:
		push_error("Could not save galaxy exploration data.")
		return

	file.store_string(JSON.stringify(save_data, "\t"))
	file.close()


# =========================================================
# LOAD
# =========================================================

func load_discoveries() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)

	if file == null:
		push_error("Could not load galaxy exploration data.")
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()

	if not parsed is Dictionary:
		push_warning("Invalid galaxy exploration save file.")
		return

	var save_data: Dictionary = parsed as Dictionary

	var planets_data: Variant = save_data.get("planets", {})
	var waypoints_data: Variant = save_data.get("waypoints", {})

	if planets_data is Dictionary:
		discovered_planets = planets_data as Dictionary

	if waypoints_data is Dictionary:
		waypoints = waypoints_data as Dictionary

	next_waypoint_number = int(
		save_data.get("next_waypoint_number", 1)
	)

	print(
		"GALAXY DATA LOADED: ",
		discovered_planets.size(),
		" planets / ",
		waypoints.size(),
		" waypoints"
	)
