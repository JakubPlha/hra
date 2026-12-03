class_name Player
extends CharacterBody2D
## Hráč: pohyb, útok, zbraně (5 slotů), náboje, brnění, zlato, inventář, XP a perky.

signal died
signal health_changed(health: int, max_health: int)
signal weapon_changed(index: int)
signal interact_prompt_changed(text: String)
signal xp_changed(xp: int, needed: int, level: int)
signal leveled_up(level: int)
signal gold_changed(gold: int)
signal inv_changed()
signal ammo_changed()

const BULLET_SCENE: PackedScene = preload("res://scenes/bullet.tscn")
const TEX_IDLE := preload("res://art/playerGrey_up1.png")
const TEX_WALK_1 := preload("res://art/playerGrey_walk1.png")
const TEX_WALK_2 := preload("res://art/playerGrey_walk2.png")

const SPEED := 300.0
const ACCEL := 2800.0
const FRICTION := 2600.0
const INVULN_TIME := 1.0
const INTERACT_RANGE := 100.0
const BASE_MAX_HEALTH := 100
const BASE_CAPACITY := 16
const CAPACITY_STEP := 4
const UPGRADE_BASE_PRICE := 50
const AMMO_PER_CELL := 50

# Perky (multiplikátory).
var speed_mult: float = 1.0
var damage_mult: float = 1.0
var fire_rate_mult: float = 1.0
var bullet_speed_mult: float = 1.0
var melee_range_mult: float = 1.0
var recoil_mult: float = 1.0
var bonus_pierce: int = 0
var perk_bonus_hp: int = 0

var base_max_health: int = BASE_MAX_HEALTH
var health: int = BASE_MAX_HEALTH
var level: int = 1
var xp: int = 0
var gold: int = 0

var weapons: Array[String] = ["knife", "", "", "", ""]
var current_weapon: int = 0
var ammo := {"light": 0, "shells": 0, "heavy": 0}
var armor := {"helmet": -1, "vest": -1, "pants": -1, "boots": -1}

var inv_capacity: int = BASE_CAPACITY
var inv_entries: Array = []
var inv_upgrades: int = 0

var aim_dir: Vector2 = Vector2.UP

var _attack_cd: float = 0.0
var _invuln: float = 0.0
var _alive: bool = true
var _walk_timer: float = 0.0
var _walk_frame: int = 0
var _nearest_interactable: Interactable = null

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _muzzle: Marker2D = $Muzzle
@onready var _flash: Sprite2D = $Muzzle/Flash


func _ready() -> void:
	add_to_group("player")
	_flash.visible = false


# ---------------------------------------------------------------------------
# Statistiky / brnění
# ---------------------------------------------------------------------------

func max_health() -> int:
	return base_max_health + perk_bonus_hp + armor_hp()


func armor_hp() -> int:
	var r: int = armor["vest"]
	return LootDB.VEST_HP[r] if r >= 0 else 0


func helmet_reduction() -> float:
	var r: int = armor["helmet"]
	return LootDB.HELMET_REDUCTION[r] if r >= 0 else 0.0


func armor_speed_bonus() -> float:
	var b := 0.0
	if int(armor["pants"]) >= 0:
		b += LootDB.PANTS_SPEED[int(armor["pants"])]
	if int(armor["boots"]) >= 0:
		b += LootDB.BOOTS_SPEED[int(armor["boots"])]
	return b


func total_speed_mult() -> float:
	return speed_mult * (1.0 + armor_speed_bonus())


# ---------------------------------------------------------------------------
# Fyzika
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _alive:
		velocity = Vector2.ZERO
		return

	_attack_cd = maxf(0.0, _attack_cd - delta)
	_invuln = maxf(0.0, _invuln - delta)

	var to_mouse: Vector2 = get_global_mouse_position() - global_position
	if to_mouse.length() > 1.0:
		aim_dir = to_mouse.normalized()
	rotation = aim_dir.angle() + PI * 0.5

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_sprite.position = _sprite.position.move_toward(Vector2.ZERO, 120.0 * delta)
	if input_dir.length() > 0.1:
		velocity = velocity.move_toward(input_dir * SPEED * total_speed_mult(), ACCEL * delta)
		_animate_walk(delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
		_sprite.texture = TEX_IDLE
		_walk_timer = 0.0
	move_and_slide()

	if weapons[current_weapon] != "":
		var w: Dictionary = current_weapon_data()
		if w.type == "melee":
			if Input.is_action_just_pressed("attack"):
				_do_melee(w)
		else:
			if Input.is_action_pressed("attack"):
				_do_shoot(w)

	for i in range(weapons.size()):
		if Input.is_action_just_pressed("weapon_%d" % (i + 1)):
			_select_weapon(i)

	_update_interactable()
	if Input.is_action_just_pressed("interact"):
		_do_interact()


func _animate_walk(delta: float) -> void:
	_walk_timer += delta
	if _walk_timer >= 0.13:
		_walk_timer = 0.0
		_walk_frame = 1 - _walk_frame
	_sprite.texture = TEX_WALK_1 if _walk_frame == 0 else TEX_WALK_2


func _do_melee(w: Dictionary) -> void:
	if _attack_cd > 0.0:
		return
	_attack_cd = w.cooldown / fire_rate_mult

	var rng_range: float = w.range * melee_range_mult
	var arc: float = minf(w.arc * melee_range_mult, 2.8)

	var swing := MeleeSwing.new()
	swing.radius = rng_range
	swing.arc = arc
	get_tree().current_scene.add_child(swing)
	swing.global_position = global_position
	swing.global_rotation = aim_dir.angle()

	var damage: float = w.damage * damage_mult
	var hit_any: bool = false
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null:
			continue
		var to: Vector2 = e.global_position - global_position
		var in_range: bool = to.length() <= rng_range + 18.0
		var in_arc: bool = absf(aim_dir.angle_to(to)) <= arc * 0.5
		var too_close: bool = to.length() < 46.0
		if in_range and (in_arc or too_close):
			e.take_damage(damage, aim_dir)
			hit_any = true
	_do_shake((3.0 if not hit_any else 7.0) * recoil_mult)


func _do_shoot(w: Dictionary) -> void:
	if _attack_cd > 0.0:
		return
	var at := String(w.get("ammo", ""))
	if ammo_count(at) <= 0:
		_attack_cd = 0.45
		_dry_fire(at)
		return

	_attack_cd = w.cooldown / fire_rate_mult

	var base: Vector2 = _muzzle.global_position
	for i in range(int(w.pellets)):
		var dir: Vector2 = aim_dir.rotated(randf_range(-w.spread, w.spread))
		var b := BULLET_SCENE.instantiate() as Bullet
		get_tree().current_scene.add_child(b)
		b.setup(base, dir, w.bullet_speed * bullet_speed_mult, w.damage * damage_mult, w.pierce + bonus_pierce, w.color)

	ammo[at] = maxi(0, ammo_count(at) - 1)
	ammo_changed.emit()

	_flash_muzzle()
	_do_shake(w.shake * recoil_mult)
	_sprite.position += Vector2(0, 5)


func _dry_fire(at: String) -> void:
	var game := get_tree().current_scene
	if game != null and game.has_method("show_toast"):
		game.call("show_toast", "Nemáš náboje: " + WeaponDB.ammo_name(at), Color(1.0, 0.6, 0.4))


func _flash_muzzle() -> void:
	_flash.visible = true
	_flash.modulate.a = 1.0
	_flash.rotation = randf_range(-0.35, 0.35)
	_flash.scale = Vector2.ONE * randf_range(0.55, 0.8)
	var tw := create_tween()
	tw.tween_property(_flash, "modulate:a", 0.0, 0.07)
	tw.tween_callback(func() -> void: _flash.visible = false)


func _do_shake(amount: float) -> void:
	var game := get_tree().current_scene
	if game != null and game.has_method("add_shake"):
		game.call("add_shake", amount)


func _select_weapon(index: int) -> void:
	if index == current_weapon or weapons[index] == "":
		return
	current_weapon = index
	_attack_cd = 0.0
	weapon_changed.emit(index)


func _update_interactable() -> void:
	var best: Interactable = null
	var best_d: float = INTERACT_RANGE
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it == null or not is_instance_valid(it) or not it.can_interact():
			continue
		var d: float = it.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = it
	if best != _nearest_interactable:
		_nearest_interactable = best
		if best == null:
			interact_prompt_changed.emit("")
		else:
			interact_prompt_changed.emit("[E]  " + best.get_prompt())


func _do_interact() -> void:
	if _nearest_interactable != null and is_instance_valid(_nearest_interactable):
		_nearest_interactable.interact(self)
	_nearest_interactable = null
	interact_prompt_changed.emit("")


# ---------------------------------------------------------------------------
# Zbraně / náboje
# ---------------------------------------------------------------------------

func current_weapon_data() -> Dictionary:
	if weapons[current_weapon] == "":
		return {}
	return WeaponDB.get_weapon(weapons[current_weapon])


func get_weapon_name() -> String:
	if weapons[current_weapon] == "":
		return "—"
	return WeaponDB.name_of(weapons[current_weapon])


func get_slots_string() -> String:
	var parts: Array[String] = []
	for i in range(weapons.size()):
		var nm: String = "—" if weapons[i] == "" else WeaponDB.name_of(weapons[i])
		parts.append("%d:%s" % [i + 1, nm])
	return "   ".join(parts)


func current_ammo_string() -> String:
	var w := current_weapon_data()
	if w.is_empty() or w.get("type", "") != "gun":
		return "—  (na blízko)"
	var at := String(w.get("ammo", ""))
	return "%d   (%s)" % [ammo_count(at), WeaponDB.ammo_name(at)]


func ammo_count(type: String) -> int:
	return int(ammo.get(type, 0))


func add_ammo(type: String, amount: int) -> void:
	if type == "" or amount <= 0:
		return
	ammo[type] = ammo_count(type) + amount
	ammo_changed.emit()
	inv_changed.emit()


func owns_weapon(id: String) -> bool:
	if id in weapons:
		return true
	for e in inv_entries:
		if e["kind"] == "weapon" and e["id"] == id:
			return true
	return false


## Vrací true, když se zbraň vešla (vybaví ji, nebo dá do inventáře).
func give_weapon(id: String) -> bool:
	for i in range(weapons.size()):
		if weapons[i] == "":
			weapons[i] = id
			current_weapon = i
			_attack_cd = 0.0
			weapon_changed.emit(i)
			inv_changed.emit()
			return true
	var slots: int = WeaponDB.inventory_slots(id)
	if free_cells() < slots:
		return false
	inv_entries.append({
		"kind": "weapon", "id": id, "slots": slots,
		"label": WeaponDB.name_of(id), "color": WeaponDB.color_of(id),
	})
	inv_changed.emit()
	return true


## Nasadí zbraň z inventáře do aktuálního slotu (a starou vrátí do inventáře).
func equip_weapon_entry(index: int) -> void:
	if index < 0 or index >= inv_entries.size():
		return
	var e: Dictionary = inv_entries[index]
	if e["kind"] != "weapon":
		return
	var old: String = weapons[current_weapon]
	weapons[current_weapon] = String(e["id"])
	inv_entries.remove_at(index)
	if old != "":
		inv_entries.append({
			"kind": "weapon", "id": old, "slots": WeaponDB.inventory_slots(old),
			"label": WeaponDB.name_of(old), "color": WeaponDB.color_of(old),
		})
	_attack_cd = 0.0
	weapon_changed.emit(current_weapon)
	inv_changed.emit()


func equip_armor(slot: String, rarity: int) -> void:
	if not armor.has(slot):
		return
	armor[slot] = rarity
	health = mini(health, max_health())
	health_changed.emit(health, max_health())
	inv_changed.emit()


# ---------------------------------------------------------------------------
# Inventář
# ---------------------------------------------------------------------------

func ammo_cells() -> int:
	var c := 0
	for t in ammo.keys():
		c += int(ceil(float(ammo_count(String(t))) / float(AMMO_PER_CELL)))
	return c


func used_cells() -> int:
	var c := ammo_cells()
	for e in inv_entries:
		c += int(e["slots"])
	return c


func free_cells() -> int:
	return inv_capacity - used_cells()


func upgrade_price() -> int:
	return UPGRADE_BASE_PRICE * int(pow(2.0, float(inv_upgrades)))


func upgrade_capacity() -> bool:
	var p := upgrade_price()
	if gold < p:
		return false
	gold -= p
	inv_upgrades += 1
	inv_capacity += CAPACITY_STEP
	gold_changed.emit(gold)
	inv_changed.emit()
	return true


# ---------------------------------------------------------------------------
# Zlato
# ---------------------------------------------------------------------------

func add_gold(amount: int) -> void:
	gold += amount
	gold_changed.emit(gold)


func spend_gold(amount: int) -> bool:
	if gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true


# ---------------------------------------------------------------------------
# Životy, XP, perky
# ---------------------------------------------------------------------------

func take_damage(amount: int) -> void:
	if not _alive or _invuln > 0.0:
		return
	var dmg: int = maxi(1, int(round(float(amount) * (1.0 - helmet_reduction()))))
	health = maxi(0, health - dmg)
	_invuln = INVULN_TIME
	health_changed.emit(health, max_health())
	_flash_damage()
	if health <= 0:
		_die()


func heal(amount: int) -> void:
	health = mini(max_health(), health + amount)
	health_changed.emit(health, max_health())


func xp_to_next() -> int:
	var l := level - 1
	return 50 + 45 * l + 8 * l * l


func add_xp(amount: int) -> void:
	if amount <= 0 or not _alive:
		return
	xp += amount
	while xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		leveled_up.emit(level)
	xp_changed.emit(xp, xp_to_next(), level)


func apply_perk(id: String) -> void:
	match id:
		"speed":
			speed_mult *= 1.10
		"damage":
			damage_mult *= 1.15
		"firerate":
			fire_rate_mult *= 1.12
		"maxhp":
			perk_bonus_hp += 25
			health = mini(max_health(), health + 25)
			health_changed.emit(health, max_health())
		"bulletspeed":
			bullet_speed_mult *= 1.20
		"melee":
			melee_range_mult *= 1.25
		"recoil":
			recoil_mult *= 0.70
		"pierce":
			bonus_pierce += 1


func _flash_damage() -> void:
	_sprite.modulate = Color(1, 0.25, 0.25)
	var tw := create_tween()
	tw.tween_property(_sprite, "modulate", Color.WHITE, 0.3)


func _die() -> void:
	_alive = false
	velocity = Vector2.ZERO
	remove_from_group("player")
	set_physics_process(false)
	_sprite.modulate = Color(0.7, 0.1, 0.1)
	rotation += 0.5
	died.emit()


func is_alive() -> bool:
	return _alive