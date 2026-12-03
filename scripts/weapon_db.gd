class_name WeaponDB
extends RefCounted
## Databáze zbraní. damage = plošné číslo. rarity 0-3 (Common..Legendary).
## Velikost v inventáři = rarity + 1 políčka.

const DEFAULT_LOADOUT: Array[String] = ["knife", "", "", "", ""]

const AMMO_NAMES := {
	"light": "Lehké náboje",
	"shells": "Broky",
	"heavy": "Těžké náboje",
}

const WEAPONS := {
	# --- Na blízko (bez nábojů) ---
	"knife": {
		"name": "Nůž", "type": "melee", "damage": 45.0, "range": 58.0, "arc": 1.8,
		"cooldown": 0.28, "rarity": 0, "color": Color(0.85, 0.92, 1.0), "icon": "melee",
	},
	"machete": {
		"name": "Mačeta", "type": "melee", "damage": 75.0, "range": 66.0, "arc": 1.7,
		"cooldown": 0.32, "rarity": 1, "color": Color(0.7, 1.0, 0.7), "icon": "melee",
	},
	"katana": {
		"name": "Katana", "type": "melee", "damage": 120.0, "range": 78.0, "arc": 2.0,
		"cooldown": 0.30, "rarity": 2, "color": Color(1.0, 0.6, 0.72), "icon": "melee",
	},
	"chainsaw": {
		"name": "Motorová pila", "type": "melee", "damage": 210.0, "range": 62.0, "arc": 2.6,
		"cooldown": 0.14, "rarity": 3, "color": Color(1.0, 0.42, 0.3), "icon": "melee",
	},
	# --- Střelné ---
	"pistol": {
		"name": "Pistole", "type": "gun", "ammo": "light", "damage": 30.0, "bullet_speed": 1150.0,
		"pellets": 1, "spread": 0.02, "cooldown": 0.20, "pierce": 0, "shake": 3.0,
		"rarity": 0, "color": Color(1.0, 0.9, 0.45), "icon": "pistol",
	},
	"smg": {
		"name": "Samopal", "type": "gun", "ammo": "light", "damage": 18.0, "bullet_speed": 1050.0,
		"pellets": 1, "spread": 0.12, "cooldown": 0.07, "pierce": 0, "shake": 2.5,
		"rarity": 1, "color": Color(1.0, 0.95, 0.5), "icon": "smg",
	},
	"shotgun": {
		"name": "Brokovnice", "type": "gun", "ammo": "shells", "damage": 16.0, "bullet_speed": 980.0,
		"pellets": 8, "spread": 0.34, "cooldown": 0.80, "pierce": 0, "shake": 11.0,
		"rarity": 1, "color": Color(1.0, 0.7, 0.3), "icon": "shotgun",
	},
	"magnum": {
		"name": "Magnum", "type": "gun", "ammo": "light", "damage": 95.0, "bullet_speed": 1350.0,
		"pellets": 1, "spread": 0.02, "cooldown": 0.38, "pierce": 1, "shake": 7.0,
		"rarity": 2, "color": Color(1.0, 0.6, 0.85), "icon": "pistol",
	},
	"auto_shotgun": {
		"name": "Automatická brokovnice", "type": "gun", "ammo": "shells", "damage": 16.0, "bullet_speed": 1000.0,
		"pellets": 8, "spread": 0.30, "cooldown": 0.30, "pierce": 0, "shake": 8.0,
		"rarity": 2, "color": Color(1.0, 0.6, 0.25), "icon": "shotgun",
	},
	"sniper": {
		"name": "Odstřelovačka", "type": "gun", "ammo": "heavy", "damage": 180.0, "bullet_speed": 1900.0,
		"pellets": 1, "spread": 0.0, "cooldown": 0.70, "pierce": 4, "shake": 8.0,
		"rarity": 2, "color": Color(0.6, 0.9, 1.0), "icon": "sniper",
	},
	"minigun": {
		"name": "Minigun", "type": "gun", "ammo": "light", "damage": 28.0, "bullet_speed": 1100.0,
		"pellets": 1, "spread": 0.16, "cooldown": 0.035, "pierce": 0, "shake": 2.0,
		"rarity": 3, "color": Color(1.0, 1.0, 0.6), "icon": "smg",
	},
	"railgun": {
		"name": "Railgun", "type": "gun", "ammo": "heavy", "damage": 700.0, "bullet_speed": 2600.0,
		"pellets": 1, "spread": 0.0, "cooldown": 1.0, "pierce": 10, "shake": 13.0,
		"rarity": 3, "color": Color(0.5, 1.0, 1.0), "icon": "sniper",
	},
}


static func get_weapon(id: String) -> Dictionary:
	return WEAPONS.get(id, WEAPONS["pistol"])


static func exists(id: String) -> bool:
	return WEAPONS.has(id)


static func name_of(id: String) -> String:
	return get_weapon(id)["name"]


static func color_of(id: String) -> Color:
	return get_weapon(id)["color"]


static func rarity_of(id: String) -> int:
	return get_weapon(id)["rarity"]


static func is_gun(id: String) -> bool:
	return get_weapon(id)["type"] == "gun"


static func ammo_type_of(id: String) -> String:
	var w := get_weapon(id)
	return String(w.get("ammo", ""))


static func ammo_name(ammo_type: String) -> String:
	return AMMO_NAMES.get(ammo_type, ammo_type)


## Kolik políček inventáře zbraň zabírá (lepší = víc).
static func inventory_slots(id: String) -> int:
	return rarity_of(id) + 1