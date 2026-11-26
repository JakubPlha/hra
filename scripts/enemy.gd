class_name Enemy
extends CharacterBody2D
## Nepřítel. Nejdřív jen stojí (nepronásleduje hráče). Když ho hráč zasáhne,
## naštve se a začne běhat za ním. HP se škálují podle "tieru" (místnosti).

signal died

const SPEED := 178.0
const ACCEL := 1500.0
const ATTACK_RANGE := 42.0
const ATTACK_COOLDOWN := 0.9
const BASE_HP := 60.0
const TIER_HP_STEP := 60.0
const DROP_CHANCE := 0.07

var tier: int = 0
var room_index: int = 0
var max_hp: float = BASE_HP
var hp: float = BASE_HP
var xp_reward: int = 20
var is_quest: bool = false

var _aggro: bool = false
var _attack_cd: float = 0.0
var _alive: bool = true
var _player: Node2D = null
var _hurt_flash: float = 0.0

@onready var _body: Node2D = $Body
@onready var _sprite: Sprite2D = $Body/Sprite2D
@onready var _bar: HealthBar = $Bar


## Zavolej před přidáním do scény.
func setup(p_tier: int, p_aggro: bool = false, p_quest: bool = false, p_room: int = 0) -> void:
	tier = p_tier
	_aggro = p_aggro
	is_quest = p_quest
	room_index = p_room


func _ready() -> void:
	max_hp = BASE_HP + TIER_HP_STEP * float(tier)
	hp = max_hp
	xp_reward = 20 + 15 * tier
	add_to_group("enemies")
	_update_bar()


func is_aggro() -> bool:
	return _aggro


func aggro() -> void:
	_aggro = true


func _physics_process(delta: float) -> void:
	if not _alive:
		return

	if _hurt_flash > 0.0:
		_hurt_flash -= delta
		if _hurt_flash <= 0.0:
			_sprite.modulate = Color.WHITE

	if not _aggro:
		velocity = velocity.move_toward(Vector2.ZERO, ACCEL * delta)
		move_and_slide()
		_update_bar()
		return

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	if _player == null:
		velocity = velocity.move_toward(Vector2.ZERO, ACCEL * delta)
		move_and_slide()
		return

	var to: Vector2 = _player.global_position - global_position
	var dist: float = to.length()
	if dist > 1.0:
		_body.rotation = to.angle()

	if dist > ATTACK_RANGE:
		velocity = velocity.move_toward(to / dist * SPEED, ACCEL * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, ACCEL * delta)
	move_and_slide()

	_attack_cd = maxf(0.0, _attack_cd - delta)
	if dist <= ATTACK_RANGE + 10.0 and _attack_cd <= 0.0:
		_attack_cd = ATTACK_COOLDOWN
		if _player.has_method("take_damage"):
			_player.call("take_damage", 1)
		_lunge()

	_update_bar()


func _lunge() -> void:
	var base := _sprite.scale
	var tw := create_tween()
	tw.tween_property(_sprite, "scale", base * 1.22, 0.07)
	tw.tween_property(_sprite, "scale", base, 0.13)


func _update_bar() -> void:
	if _bar == null:
		return
	_bar.ratio = clampf(hp / max_hp, 0.0, 1.0)
	_bar.visible = _aggro or hp < max_hp


func take_damage(amount: float, dir: Vector2) -> void:
	if not _alive:
		return
	hp -= amount
	_aggro = true
	_hurt_flash = 0.1
	_sprite.modulate = Color(1.0, 0.4, 0.4)
	_update_bar()
	if hp <= 0.0:
		_die(dir)


func _die(dir: Vector2) -> void:
	_alive = false
	remove_from_group("enemies")
	set_physics_process(false)
	_bar.visible = false

	var blood := Blood.new()
	get_tree().current_scene.add_child(blood)
	blood.global_position = global_position

	# Vzácný drop zbraně.
	if randf() < DROP_CHANCE:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var pk := Pickup.new()
		pk.weapon_id = WeaponDB.random_pickup_for_tier(tier, rng)
		get_tree().current_scene.add_child(pk)
		pk.global_position = global_position

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "global_position", global_position + dir.normalized() * 14.0, 0.15)
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(queue_free)

	died.emit()