extends Node2D
## Hlavní správa hry: budova s místnostmi. Každá místnost má jednoho NPC (jednorázový úkol),
## nepřátele s víc HP, bednu a jedny dveře dál (otevřou se po vyčištění). XP, levely a perky.

const WALL_TEX := preload("res://assets/generated/wall_neon.png")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const NPC_SCENE := preload("res://scenes/npc.tscn")

const SIDE := 60.0
const ROOM_W := 1100.0
const ROOM_H := 900.0
const ROOM_COUNT := 5
const DOOR_H := 220.0
const TOTAL_W := SIDE + ROOM_COUNT * (ROOM_W + SIDE)
const TOTAL_H := SIDE * 2.0 + ROOM_H

const SPAWN_POINT := Vector2(300, 510)
const ROOM_ENEMY_COUNT := [3, 5, 8, 12, 16]
## Odměna z úkolu. "" = jen XP (platí od 4. questu dál).
const ROOM_REWARD := ["pistol", "smg", "shotgun", "", ""]
const ROOM_XP_BONUS := [60, 100, 150, 220, 320]

var _shake: float = 0.0
var _game_over: bool = false
var _enemies_left: int = 0
var _wall_rects: Array[Rect2] = []
var _rng := RandomNumberGenerator.new()
var _rooms: Array = []
var _case_busy: bool = false
var _toast_timer: float = 0.0
var _pending_perks: int = 0
var _perk_showing: bool = false

@onready var _player: Player = $Player
@onready var _enemies_root: Node2D = $Enemies
@onready var _walls_root: Node2D = $Walls
@onready var _camera: Camera2D = $Player/Camera2D
@onready var _crosshair: Crosshair = $Crosshair

var _case_ui: CaseUI
var _perk_ui: PerkUI

var _health_label: Label
var _weapon_label: Label
var _enemy_label: Label
var _room_label: Label
var _quest_label: Label
var _prompt_label: Label
var _toast_label: Label
var _message_label: Label
var _xp_fill: ColorRect
var _level_label: Label

const XP_BAR_W := 300.0


func _ready() -> void:
	_rng.randomize()
	get_window().min_size = Vector2i(640, 360)
	_build_hud()

	_case_ui = CaseUI.new()
	add_child(_case_ui)
	_case_ui.finished.connect(_on_case_finished)
	_perk_ui = PerkUI.new()
	add_child(_perk_ui)
	_perk_ui.chosen.connect(_on_perk_chosen)

	_build_building()

	_player.died.connect(_on_player_died)
	_player.health_changed.connect(_on_health_changed)
	_player.weapon_changed.connect(_on_weapon_changed)
	_player.interact_prompt_changed.connect(_on_prompt_changed)
	_player.xp_changed.connect(_on_xp_changed)
	_player.leveled_up.connect(_on_leveled_up)

	_on_health_changed(_player.health, _player.max_health)
	_on_weapon_changed(_player.current_weapon)
	_on_xp_changed(_player.xp, _player.xp_to_next(), _player.level)
	_update_enemy_label()
	_update_quest_label()

	show_toast("Místnost 1: promluv s postavou a přijmi úkol", Color(0.8, 0.9, 1.0))


func _process(delta: float) -> void:
	_crosshair.global_position = get_global_mouse_position()

	if _shake > 0.0:
		_shake = move_toward(_shake, 0.0, 55.0 * delta)
		_camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	elif _camera.offset != Vector2.ZERO:
		_camera.offset = Vector2.ZERO

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			var tw := create_tween()
			tw.tween_property(_toast_label, "modulate:a", 0.0, 0.5)

	_update_quest_label()

	if _game_over and Input.is_physical_key_pressed(KEY_R):
		get_tree().reload_current_scene()


func add_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


# ---------------------------------------------------------------------------
# Budova
# ---------------------------------------------------------------------------

func _room_rect(i: int) -> Rect2:
	return Rect2(SIDE + float(i) * (ROOM_W + SIDE), SIDE, ROOM_W, ROOM_H)


func _build_building() -> void:
	# Obvod.
	_make_wall(Rect2(0, 0, TOTAL_W, SIDE))
	_make_wall(Rect2(0, TOTAL_H - SIDE, TOTAL_W, SIDE))
	_make_wall(Rect2(0, 0, SIDE, TOTAL_H))
	_make_wall(Rect2(TOTAL_W - SIDE, 0, SIDE, TOTAL_H))

	var cy := SIDE + ROOM_H * 0.5

	for i in range(ROOM_COUNT):
		var r := _room_rect(i)
		var rx := r.position.x

		# Sloupky na okrajích místnosti.
		_make_wall(Rect2(rx + 80.0, SIDE + 70.0, 120.0, 120.0))
		_make_wall(Rect2(rx + ROOM_W - 200.0, SIDE + 70.0, 120.0, 120.0))

		# Stěna mezi místnostmi + dveře (kromě poslední místnosti).
		var door: Node = null
		if i < ROOM_COUNT - 1:
			var xb: float = rx + ROOM_W
			_make_wall(Rect2(xb, 0, SIDE, cy - DOOR_H * 0.5))
			_make_wall(Rect2(xb, cy + DOOR_H * 0.5, SIDE, TOTAL_H - (cy + DOOR_H * 0.5)))
			door = _make_door(Rect2(xb, cy - DOOR_H * 0.5, SIDE, DOOR_H), i)

		var room := {
			"index": i, "rect": r, "npc": null, "door": door,
			"enemies": [] as Array, "target": 0, "killed": 0,
			"accepted": false, "cleared": false,
		}
		_rooms.append(room)

		_spawn_npc(room)
		_spawn_crate(room)
		_spawn_room_enemies(room)


func _make_wall(rect: Rect2) -> void:
	_wall_rects.append(rect)

	var body := StaticBody2D.new()
	body.add_to_group("walls")
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.position + rect.size * 0.5

	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = rect.size
	shape.shape = rs
	body.add_child(shape)

	var spr := Sprite2D.new()
	spr.texture = WALL_TEX
	spr.centered = false
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	spr.region_enabled = true
	spr.region_rect = Rect2(0, 0, rect.size.x, rect.size.y)
	spr.position = -rect.size * 0.5
	body.add_child(spr)

	_walls_root.add_child(body)


func _make_door(rect: Rect2, _room_index: int) -> Node:
	var body := StaticBody2D.new()
	body.add_to_group("walls")
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.position + rect.size * 0.5

	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = rect.size
	shape.shape = rs
	body.add_child(shape)

	var spr := Sprite2D.new()
	spr.texture = WALL_TEX
	spr.modulate = Color(1.0, 0.45, 0.45)
	spr.centered = false
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	spr.region_enabled = true
	spr.region_rect = Rect2(0, 0, rect.size.x, rect.size.y)
	spr.position = -rect.size * 0.5
	body.add_child(spr)

	_walls_root.add_child(body)
	return body


func _spawn_npc(room: Dictionary) -> void:
	var npc := NPC_SCENE.instantiate() as QuestNpc
	add_child(npc)
	npc.room_index = room.index
	npc.global_position = Vector2(room.rect.position.x + 180.0, SIDE + ROOM_H * 0.5)
	room.npc = npc


func _spawn_crate(room: Dictionary) -> void:
	var crate := Crate.new()
	crate.pool_tier = room.index
	add_child(crate)
	crate.global_position = Vector2(room.rect.position.x + ROOM_W * 0.5, SIDE + ROOM_H - 120.0)


func _spawn_room_enemies(room: Dictionary) -> void:
	var i: int = room.index
	var count: int = ROOM_ENEMY_COUNT[i]
	var rx: float = room.rect.position.x
	for k in range(count):
		var col: int = k % 4
		var row: int = int(k / 4.0)
		var p := Vector2(rx + 320.0 + float(col) * 200.0, SIDE + 240.0 + float(row) * 180.0)
		if _inside_any_wall(p, 30.0):
			continue
		var e := ENEMY_SCENE.instantiate() as Enemy
		e.setup(i, false, false, i)
		_enemies_root.add_child(e)
		e.global_position = p
		e.died.connect(_on_enemy_died.bind(e))
		room.enemies.append(e)
		_enemies_left += 1
	room.target = room.enemies.size()
	_update_enemy_label()


func _inside_any_wall(p: Vector2, margin: float) -> bool:
	for r in _wall_rects:
		if r.grow(margin).has_point(p):
			return true
	return false


# ---------------------------------------------------------------------------
# Úkoly místností
# ---------------------------------------------------------------------------

func room_quest_available(i: int) -> bool:
	if i < 0 or i >= _rooms.size():
		return false
	var room: Dictionary = _rooms[i]
	return not room.accepted and not room.cleared


func accept_room_quest(i: int) -> void:
	if i < 0 or i >= _rooms.size():
		return
	var room: Dictionary = _rooms[i]
	if room.accepted or room.cleared:
		return
	room.accepted = true
	_update_quest_label()
	if room.killed >= room.target:
		_complete_room(room)
	else:
		show_toast("Úkol přijat: vyčisti místnost %d  (%d/%d)" % [i + 1, room.killed, room.target], Color(1.0, 0.9, 0.4))


func _complete_room(room: Dictionary) -> void:
	if room.cleared:
		return
	room.cleared = true

	if room.door != null and is_instance_valid(room.door):
		var tw := create_tween()
		tw.tween_property(room.door, "modulate:a", 0.0, 0.5)
		tw.tween_callback(room.door.queue_free)

	var idx: int = room.index
	_player.add_xp(ROOM_XP_BONUS[idx])
	var reward: String = ROOM_REWARD[idx]
	if reward != "":
		_player.give_weapon(reward)
		show_toast("Místnost %d vyčištěna!  Odměna: %s  →  dveře se otevřely" % [idx + 1, WeaponDB.name_of(reward)], Color(0.5, 1.0, 0.6))
	else:
		show_toast("Místnost %d vyčištěna!  Odměna: %d XP  →  dveře se otevřely" % [idx + 1, ROOM_XP_BONUS[idx]], Color(0.5, 1.0, 0.6))
	_update_quest_label()


func _current_room_index() -> int:
	var x := _player.global_position.x
	return clampi(int((x - SIDE) / (ROOM_W + SIDE)), 0, ROOM_COUNT - 1)


# ---------------------------------------------------------------------------
# Signály
# ---------------------------------------------------------------------------

func _on_enemy_died(e: Enemy) -> void:
	_enemies_left = maxi(0, _enemies_left - 1)
	_update_enemy_label()
	_player.add_xp(e.xp_reward)
	if e.room_index >= 0 and e.room_index < _rooms.size():
		var room: Dictionary = _rooms[e.room_index]
		room.killed += 1
		if room.accepted and not room.cleared and room.killed >= room.target:
			_complete_room(room)
	_update_quest_label()


func _on_player_died() -> void:
	if _game_over:
		return
	_game_over = true
	_message_label.text = "ZEMŘEL JSI\nStiskni R pro novou hru"
	_message_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	_message_label.visible = true


func _on_health_changed(health: int, max_health: int) -> void:
	_health_label.text = "ŽIVOTY: %d/%d" % [health, max_health]


func _on_weapon_changed(_index: int) -> void:
	_weapon_label.text = _player.get_slots_string()


func _on_prompt_changed(text: String) -> void:
	_prompt_label.text = text
	_prompt_label.visible = text != ""


func _on_xp_changed(xp: int, needed: int, level: int) -> void:
	_xp_fill.size.x = XP_BAR_W * clampf(float(xp) / float(maxi(1, needed)), 0.0, 1.0)
	_level_label.text = "LEVEL %d    XP %d / %d" % [level, xp, needed]


func _on_leveled_up(_level: int) -> void:
	_pending_perks += 1
	if not _perk_showing:
		_show_next_perk()


func _show_next_perk() -> void:
	if _pending_perks <= 0:
		return
	_perk_showing = true
	get_tree().paused = true
	_perk_ui.show_choices(PerkDB.random_three(_rng))


func _on_perk_chosen(id: String) -> void:
	_player.apply_perk(id)
	_pending_perks -= 1
	if _pending_perks > 0:
		_perk_ui.show_choices(PerkDB.random_three(_rng))
	else:
		_perk_showing = false
		get_tree().paused = false


# ---------------------------------------------------------------------------
# Bedny (ruleta jako v CS)
# ---------------------------------------------------------------------------

func open_case(tier: int) -> void:
	if _case_busy or _game_over:
		return
	_case_busy = true
	var pool: Array = WeaponDB.case_pool(tier)
	var winner: String = WeaponDB.weighted_winner(pool, _rng)
	get_tree().paused = true
	_case_ui.open(pool, winner)


func _on_case_finished(weapon_id: String) -> void:
	get_tree().paused = false
	_case_busy = false
	_player.give_weapon(weapon_id)
	show_toast("Z bedny: " + WeaponDB.name_of(weapon_id), WeaponDB.color_of(weapon_id))


# ---------------------------------------------------------------------------
# HUD
# ---------------------------------------------------------------------------

func _update_enemy_label() -> void:
	_enemy_label.text = "NEPŘÁTELÉ: %d" % _enemies_left


func _update_quest_label() -> void:
	var i := _current_room_index()
	_room_label.text = "MÍSTNOST  %d / %d" % [i + 1, ROOM_COUNT]
	var room: Dictionary = _rooms[i]
	if room.cleared:
		_quest_label.visible = false
		return
	if room.accepted:
		_quest_label.text = "ÚKOL:  vyčisti místnost  (%d / %d)" % [room.killed, room.target]
		_quest_label.visible = true
	else:
		_quest_label.text = "Promluv s postavou a přijmi úkol  (nepřátelé: %d)" % room.target
		_quest_label.visible = true


func show_toast(text: String, color: Color) -> void:
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", color)
	_toast_label.modulate.a = 1.0
	_toast_label.visible = true
	_toast_timer = 3.5


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	_health_label = _make_label(root, HORIZONTAL_ALIGNMENT_LEFT, 26)
	_health_label.offset_left = 22.0
	_health_label.offset_top = 14.0
	_health_label.offset_right = 460.0
	_health_label.offset_bottom = 50.0

	_weapon_label = _make_label(root, HORIZONTAL_ALIGNMENT_LEFT, 20)
	_weapon_label.offset_left = 22.0
	_weapon_label.offset_top = 48.0
	_weapon_label.offset_right = 1000.0
	_weapon_label.offset_bottom = 78.0

	_xp_fill = ColorRect.new()
	_xp_fill.color = Color(0.4, 0.7, 1.0)
	_xp_fill.position = Vector2(24, 88)
	_xp_fill.size = Vector2(0, 12)
	root.add_child(_xp_fill)

	var xp_bg := ColorRect.new()
	xp_bg.color = Color(0, 0, 0, 0.6)
	xp_bg.position = Vector2(22, 86)
	xp_bg.size = Vector2(XP_BAR_W + 4.0, 16.0)
	xp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(xp_bg)
	# přesun popředí
	root.move_child(_xp_fill, root.get_child_count() - 1)

	_level_label = _make_label(root, HORIZONTAL_ALIGNMENT_LEFT, 18)
	_level_label.offset_left = 22.0
	_level_label.offset_top = 106.0
	_level_label.offset_right = 560.0
	_level_label.offset_bottom = 134.0

	_room_label = _make_label(root, HORIZONTAL_ALIGNMENT_RIGHT, 24)
	_room_label.anchor_left = 1.0
	_room_label.anchor_right = 1.0
	_room_label.offset_left = -400.0
	_room_label.offset_top = 14.0
	_room_label.offset_right = -22.0
	_room_label.offset_bottom = 48.0

	_enemy_label = _make_label(root, HORIZONTAL_ALIGNMENT_RIGHT, 20)
	_enemy_label.anchor_left = 1.0
	_enemy_label.anchor_right = 1.0
	_enemy_label.offset_left = -400.0
	_enemy_label.offset_top = 46.0
	_enemy_label.offset_right = -22.0
	_enemy_label.offset_bottom = 76.0

	_quest_label = _make_label(root, HORIZONTAL_ALIGNMENT_CENTER, 22)
	_quest_label.anchor_left = 0.5
	_quest_label.anchor_right = 0.5
	_quest_label.offset_left = -420.0
	_quest_label.offset_right = 420.0
	_quest_label.offset_top = 140.0
	_quest_label.offset_bottom = 176.0

	_toast_label = _make_label(root, HORIZONTAL_ALIGNMENT_CENTER, 26)
	_toast_label.anchor_left = 0.5
	_toast_label.anchor_right = 0.5
	_toast_label.offset_left = -500.0
	_toast_label.offset_right = 500.0
	_toast_label.offset_top = 188.0
	_toast_label.offset_bottom = 232.0
	_toast_label.visible = false

	var hint := _make_label(root, HORIZONTAL_ALIGNMENT_CENTER, 18)
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.anchor_right = 1.0
	hint.offset_top = -38.0
	hint.offset_bottom = -12.0
	hint.add_theme_color_override("font_color", Color(0.8, 0.85, 1.0, 0.85))
	hint.text = "WASD pohyb   •   mezerník / klik = útok   •   1-5 zbraně   •   E sebrat / promluvit / otevřít bednu"

	_prompt_label = _make_label(root, HORIZONTAL_ALIGNMENT_CENTER, 24)
	_prompt_label.anchor_top = 1.0
	_prompt_label.anchor_bottom = 1.0
	_prompt_label.anchor_right = 1.0
	_prompt_label.offset_top = -84.0
	_prompt_label.offset_bottom = -48.0
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.5))
	_prompt_label.visible = false

	_message_label = _make_label(root, HORIZONTAL_ALIGNMENT_CENTER, 44)
	_message_label.anchor_right = 1.0
	_message_label.anchor_bottom = 1.0
	_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message_label.visible = false


func _make_label(parent: Control, align: HorizontalAlignment, font_size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l