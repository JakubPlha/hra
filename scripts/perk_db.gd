class_name PerkDB
extends RefCounted
## Nabídka pasivních perků při level-upu.

const PERKS := {
	"speed": {"name": "Rychlé nohy", "desc": "+10 % rychlost pohybu"},
	"damage": {"name": "Silné paže", "desc": "+15 % poškození"},
	"firerate": {"name": "Rychlá ruka", "desc": "+12 % rychlost střelby"},
	"maxhp": {"name": "Tvrdá kůže", "desc": "+1 maximální život"},
	"bulletspeed": {"name": "Daleký dostřel", "desc": "+20 % rychlost střel"},
	"melee": {"name": "Široký záběr", "desc": "+25 % dosah na blízko"},
	"recoil": {"name": "Pevná ruka", "desc": "-30 % zpětný ráz"},
	"pierce": {"name": "Průbojné náboje", "desc": "+1 průbojnost střel"},
}


static func get_perk(id: String) -> Dictionary:
	return PERKS.get(id, PERKS["damage"])


static func random_three(rng: RandomNumberGenerator) -> Array[String]:
	var ids: Array[String] = []
	for k in PERKS.keys():
		ids.append(k)
	for i in range(ids.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp := ids[i]
		ids[i] = ids[j]
		ids[j] = tmp
	var out: Array[String] = []
	for i in range(mini(3, ids.size())):
		out.append(ids[i])
	return out