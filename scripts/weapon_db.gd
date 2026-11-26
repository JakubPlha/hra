class_name WeaponDB
extends RefCounted
## Centrální databáze zbraní. Klíč = id zbraně.
## damage je plošné číslo (počet bodů života, které zbraň ubere).

const DEFAULT_LOADOUT: Array[String] = ["knife", "pistol", "shotgun", "smg", "sniper"]

const WEAPONS := {
	"knife": {
		"name": "Nůž", "type": "melee", "damage": 45.0, "range": 58.0, "arc": 1.8,
		"cooldown": 0.28, "rarity": 0, "color": Color(0.85, 0.92, 1.0), "icon": "melee",
	},
	"pistol": {
		"name": "Pistole", "type": "gun", "damage": 30.0, "bullet_speed": 1150.0,
		"pellets": 1, "spread": 0.02, "cooldown": 0.20, "pierce": 0, "shake": 3.0,
		"rarity": 0, "color": Color(1.0, 0.9, 0.45), "icon": "pistol",
	},
	"shotgun": {
		"name": "Brokovnice", "type": "gun", "damage": 16.0, "bullet_speed": 980.0,
		"pellets": 8, "spread": 0.34, "cooldown": 0.80, "pierce": 0, "shake": 11.0,
		"rarity": 0, "color": Color(1.0, 0.7, 0.3), "icon": "shotgun",
	},
	"smg": {
		"name": "Samopal", "type": "gun", "damage": 18.0, "bullet_speed": 1050.0,
		"pellets": 1, "spread": 0.12, "cooldown": 0.07, "pierce": 0, "shake": 2.5,
		"rarity": 1, "color": Color(1.0, 0.95, 0.5), "icon": "smg",
	},
	"sniper": {
		"name": "Odstřelovačka", "type": "gun", "damage": 180.0, "bullet_speed": 1900.0,
		"pellets": 1, "spread": 0.0, "cooldown": 0.70, "pierce": 4, "shake": 8.0,
		"rarity": 2, "color": Color(0.6, 0.9, 1.0), "icon": "sniper",
	},
	"magnum": {
		"name": "Magnum", "type": "gun", "damage": 95.0, "bullet_speed": 1350.0,
		"pellets": 1, "spread": 0.02, "cooldown": 0.38, "pierce": 1, "shake": 7.0,
		"rarity": 2, "color": Color(1.0, 0.6, 0.85), "icon": "pistol",
	},
	"auto_shotgun": {
		"name": "Automatická brokovnice", "type": "gun", "damage": 16.0, "bullet_speed": 1000.0,
		"pellets": 8, "spread": 0.30, "cooldown": 0.30, "pierce": 0, "shake": 8.0,
		"rarity": 3, "color": Color(1.0, 0.6, 0.25), "icon": "shotgun",
	},
	"minigun": {
		"name": "Minigun", "type": "gun", "damage": 28.0, "bullet_speed": 1100.0,
		"pellets": 1, "spread": 0.16, "cooldown": 0.035, "pierce": 0, "shake": 2.0,
		"rarity": 3, "color": Color(1.0, 1.0, 0.6), "icon": "smg",
	},
	"railgun": {
		"name": "Railgun", "type": "gun", "damage": 700.0, "bullet_speed": 2600.0,
		"pellets": 1, "spread": 0.0, "cooldown": 1.0, "pierce": 10, "shake": 13.0,
		"rarity": 4, "color": Color(0.5, 1.0, 1.0), "icon": "sniper",
	},
}

## Obsah beden (ruleta) podle místnosti.
const CASE_POOLS := {
	0: ["pistol", "smg", "shotgun"],
	1: ["pistol", "smg", "shotgun", "magnum"],
	2: ["smg", "shotgun", "magnum", "auto_shotgun"],
	3: ["shotgun", "magnum", "auto_shotgun", "minigun"],
	4: ["magnum", "auto_shotgun", "minigun", "railgun"],
}

## Zbraně, které může hráč najít na mapě, podle "tieru" (vzdálenosti na mapě).
const PICKUPS_BY_TIER := {
	0: ["pistol", "smg"],
	1: ["smg", "magnum"],
	2: ["magnum", "auto_shotgun"],
	3: ["auto_shotgun", "minigun"],
	4: ["minigun", "railgun"],
}


static func get_weapon(id: String) -> Dictionary:
	return WEAPONS.get(id, WEAPONS["pistol"])


static func name_of(id: String) -> String:
	return get_weapon(id)["name"]


static func color_of(id: String) -> Color:
	return get_weapon(id)["color"]


static func rarity_of(id: String) -> int:
	return get_weapon(id)["rarity"]


static func random_pickup_for_tier(tier: int, rng: RandomNumberGenerator) -> String:
	var t: int = clampi(tier, 0, 4)
	var pool: Array = PICKUPS_BY_TIER[t]
	return pool[rng.randi_range(0, pool.size() - 1)]


static func case_pool(room: int) -> Array:
	return CASE_POOLS.get(clampi(room, 0, 4), CASE_POOLS[0])


static func _rarity_weight(r: int) -> float:
	match r:
		0:
			return 40.0
		1:
			return 25.0
		2:
			return 15.0
		3:
			return 7.0
		_:
			return 3.0


## Vážený náhodný výherce podle vzácnosti (raritnější = méně časté).
static func weighted_winner(pool: Array, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	var weights: Array[float] = []
	for id in pool:
		var w := _rarity_weight(rarity_of(String(id)))
		weights.append(w)
		total += w
	var r := rng.randf() * total
	for i in range(pool.size()):
		r -= weights[i]
		if r <= 0.0:
			return String(pool[i])
	return String(pool[pool.size() - 1])