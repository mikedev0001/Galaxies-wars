
extends Node

# GALACTIC FRONTIER - GLOBAL ECONOMY MANAGER

signal credits_changed(new_amount: int)
signal ammunition_changed(new_amount: int)
signal rockets_changed(new_amount: int)
signal repair_kits_changed(new_amount: int)
signal inventory_changed


# ==========================================
# MARKET PRICES
# ==========================================

const ROCKET_LAUNCHER_PRICE: int = 3500
const ROCKET_PACK_PRICE: int = 500
const ROCKETS_PER_PACK: int = 5


# ==========================================
# PLAYER RESOURCES
# ==========================================

var credits: int = 10000

var ammunition: int = 300
var maximum_ammunition: int = 500

var rockets: int = 0
var maximum_rockets: int = 30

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
# MACHINE-GUN AMMUNITION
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
# ROCKET LAUNCHER
# ==========================================

func has_rocket_launcher() -> bool:
	return has_upgrade("rocket_launcher")


func purchase_rocket_launcher() -> bool:
	if has_rocket_launcher():
		return false

	if not try_spend_credits(ROCKET_LAUNCHER_PRICE):
		return false

	unlock_upgrade("rocket_launcher")

	return true


# ==========================================
# ROCKET AMMUNITION
# ==========================================

func add_rockets(amount: int) -> int:
	if amount <= 0:
		return 0

	if not has_rocket_launcher():
		return 0

	var previous_amount: int = rockets

	rockets = mini(
		rockets + amount,
		maximum_rockets
	)

	var added_amount: int = rockets - previous_amount

	if added_amount > 0:
		rockets_changed.emit(rockets)
		inventory_changed.emit()

	return added_amount


func consume_rocket() -> bool:
	if not has_rocket_launcher():
		return false

	if rockets <= 0:
		return false

	rockets -= 1

	rockets_changed.emit(rockets)
	inventory_changed.emit()

	return true


func purchase_rocket_pack() -> bool:
	if not has_rocket_launcher():
		return false

	# Do not charge for a pack that cannot fit.
	if rockets + ROCKETS_PER_PACK > maximum_rockets:
		return false

	if not try_spend_credits(ROCKET_PACK_PRICE):
		return false

	add_rockets(ROCKETS_PER_PACK)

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
