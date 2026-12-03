class_name LootDB
extends RefCounted
## Vzácné bedny: ceny, šance a obsah. Kategorie: "melee", "gun", "armor".

const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary"]
## Cena za bednu dané vzácnosti (každá ~3x dražší).
const RARITY_PRICES := [20, 60, 180, 540]
const RARITY_COLORS := [
	Color(0.78, 0.80, 0.84),
	Color(0.32, 0.92, 0.42),
	Color(0.74, 0.40, 1.0),
	Color(1.0, 0.76, 0.22),
]

const CATEGORIES := ["melee", "gun", "armor"]
const CATEGORY_NAMES := {
	"melee": "Zbraně na blízko",
	"gun": "Střelné zbraně",
	"armor": "Brnění",
}

## Šance na předmět dané vzácnosti podle vzácnosti bedny: [common, rare, epic, legendary].
const RARITY_TABLE := {
	0: [70, 22, 6, 2],
	1: [35, 40, 18, 7],
	2: [12, 30, 40, 18],
	3: [3, 12, 35, 50],
}

const MELEE_BY_RARITY := {
	0: ["knife"],
	1: ["machete"],
	2: ["katana"],
	3: ["chainsaw"],
}
const GUN_BY_RARITY := {
	0: ["pistol"],
	1: ["smg", "shotgun"],
	2: ["magnum", "auto_shotgun", "sniper"],
	3: ["minigun", "railgun"],
}

const ARMOR_SLOTS := ["helmet", "vest", "pants", "boots"]
const ARMOR_SLOT_NAMES := {"helmet": "Helma", "vest": "Vesta", "pants": "Kalhoty", "boots": "Boty"}

# Účinky brnění podle vzácnosti (index 0-3).
const HELMET_REDUCTION := [0.08, 0.14, 0.20, 0.28]
const VEST_HP := [20, 35, 50, 70]
const PANTS_SPEED := [0.04, 0.08, 0.12, 0.16]
const BOOTS_SPEED := [0.03, 0.06, 0.09, 0.12]

const START_AMMO_ON_NEW_GUN := 90
const AMMO_ON_DUPLICATE := 90
const MELEE_DUPLICATE_GOLD := 12


static func rarity_name(r: int) -> String:
	return RARITY_NAMES[clampi(r, 0, 3)]


static func rarity_color(r: int) -> Color:
	return RARITY_COLORS[clampi(r, 0, 3)]


static func price(rarity: int) -> int:
	return RARITY_PRICES[clampi(rarity, 0, 3)]


static func armor_name(slot: String, rarity: int) -> String:
	return "%s (%s)" % [ARMOR_SLOT_NAMES.get(slot, slot), rarity_name(rarity)]


static func _roll_rarity(crate_rarity: int, rng: RandomNumberGenerator) -> int:
	var w: Array = RARITY_TABLE[clampi(crate_rarity, 0, 3)]
	var total := 0
	for x in w:
		total += int(x)
	var r := rng.randi_range(1, total)
	var acc := 0
	for i in range(w.size()):
		acc += int(w[i])
		if r <= acc:
			return i
	return 0


## Vylosuje předmět z bedny. Vrací deskriptor předmětu.
static func roll(category: String, crate_rarity: int, rng: RandomNumberGenerator) -> Dictionary:
	var r := _roll_rarity(crate_rarity, rng)
	if category == "armor":
		var slot: String = ARMOR_SLOTS[rng.randi_range(0, ARMOR_SLOTS.size() - 1)]
		return {
			"kind": "armor", "slot": slot, "rarity": r,
			"name": armor_name(slot, r), "color": RARITY_COLORS[r],
		}
	var table: Dictionary = MELEE_BY_RARITY if category == "melee" else GUN_BY_RARITY
	var ids: Array = table[r]
	var id: String = ids[rng.randi_range(0, ids.size() - 1)]
	return {
		"kind": "weapon", "id": id, "rarity": WeaponDB.rarity_of(id),
		"name": WeaponDB.name_of(id), "color": WeaponDB.color_of(id),
	}


## Seznam předmětů pro zobrazení v ruletě (jméno + barva).
static func display_pool(category: String) -> Array:
	var out: Array = []
	if category == "armor":
		for slot in ARMOR_SLOTS:
			for r in range(4):
				out.append({"name": armor_name(slot, r), "color": RARITY_COLORS[r]})
		return out
	var table: Dictionary = MELEE_BY_RARITY if category == "melee" else GUN_BY_RARITY
	for r in range(4):
		for id in table[r]:
			out.append({"name": WeaponDB.name_of(id), "color": WeaponDB.color_of(id)})
	return out