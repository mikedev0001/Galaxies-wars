
extends Node

# GALACTIC FRONTIER - GLOBAL ECONOMY MANAGER

signal credits_changed(new_amount: int)
signal ammunition_changed(new_amount: int)
signal repair_kits_changed(new_amount: int)
signal inventory_changed


# ==========================================
# PLAYER RESOURCES
# ==========================================

var credits: int = 10000

var ammunition: int = 300
var maximum_ammunition: int = 500

var repair_kits: int = 0


# ==========================================
# POWERUPS AND SHIP UPGRADES
# ==========================================

var purchased_powerups: Array[String] = []
var unlocked_upgrades: Array[String] = []


# ==========================================
# CREDITS
# ==========================================

func add_credits(amount: int) -> void:
	if amount <= 0:
		return

	credits += amount
	credits_changed.emit(credits)


func try_spend_credits(amount: int) -> bool:
	if amount <= 0 or credits < amount:
		return false

	credits -= amount
	credits_changed.emit(credits)

	return true


# ==========================================
# AMMUNITION
# ==========================================

func add_ammunition(amount: int) -> int:
	if amount <= 0:
		return 0

	var previous_amount: int = ammunition

	ammunition = mini(
		ammunition + amount,
		maximum_ammunition
	)

	var added_amount: int = ammunition - previous_amount

	if added_amount > 0:
		ammunition_changed.emit(ammunition)
		inventory_changed.emit()

	return added_amount


func consume_ammunition(amount: int = 1) -> bool:
	if amount <= 0 or ammunition < amount:
		return false

	ammunition -= amount

	ammunition_changed.emit(ammunition)
	inventory_changed.emit()

	return true


# ==========================================
# REPAIR KITS
# ==========================================

func add_repair_kits(amount: int) -> void:
	if amount <= 0:
		return

	repair_kits += amount

	repair_kits_changed.emit(repair_kits)
	inventory_changed.emit()


# ==========================================
# POWERUPS
# ==========================================

func add_powerup(powerup_id: String) -> void:
	if powerup_id.is_empty():
		return

	if purchased_powerups.has(powerup_id):
		return

	purchased_powerups.append(powerup_id)
	inventory_changed.emit()


# ==========================================
# SHIP UPGRADES
# ==========================================

func unlock_upgrade(upgrade_id: String) -> void:
	if upgrade_id.is_empty():
		return

	if unlocked_upgrades.has(upgrade_id):
		return

	unlocked_upgrades.append(upgrade_id)
	inventory_changed.emit()


func has_upgrade(upgrade_id: String) -> bool:
	return unlocked_upgrades.has(upgrade_id)
