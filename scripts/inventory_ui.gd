class_name InventoryUI
extends CanvasLayer
## Inventář (Tab): mřížka omezené velikosti, vybavené zbraně, brnění, náboje.
## Kliknutím na zbraň v inventáři ji nasadíš do aktuálního slotu.

const GRID_COLS := 6
const CELL := 64.0
const GAP := 6.0
const STEP := 70.0

var player: Player = null

var _root: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 44
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	visible = false


func open(p: Player) -> void:
	player = p
	refresh()
	visible = true


func close() -> void:
	visible = false


func refresh() -> void:
	if player == null:
		return
	for c in _root.get_children():
		_root.remove_child(c)
		c.queue_free()

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	var panel := Control.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -500.0
	panel.offset_right = 500.0
	panel.offset_top = -345.0
	panel.offset_bottom = 345.0
	_root.add_child(panel)

	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.09, 0.13, 0.99)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(bg)

	_add_label(panel, "INVENTÁŘ", 28, Vector2(30, 10), Vector2(400, 40), Color(1, 1, 1))
	_add_label(panel, "ZLATO: %d" % player.gold, 20, Vector2(30, 50), Vector2(300, 30), Color(1.0, 0.85, 0.3))
	_add_label(panel, "MÍSTA: %d / %d" % [player.used_cells(), player.inv_capacity], 20, Vector2(30, 78), Vector2(320, 30), Color(0.8, 0.9, 1.0))

	var up := Button.new()
	up.focus_mode = Control.FOCUS_NONE
	up.position = Vector2(610, 52)
	up.size = Vector2(360, 52)
	up.text = "Vylepšit inventář  +%d místa  =  %d zlata" % [Player.CAPACITY_STEP, player.upgrade_price()]
	up.add_theme_font_size_override("font_size", 16)
	up.pressed.connect(_on_upgrade)
	panel.add_child(up)

	_build_grid(panel)
	_build_equipment(panel)

	var hint := Label.new()
	hint.text = "Klikni na zbraň v inventáři = nasadí se do slotu %d      •      Tab = zavřít" % (player.current_weapon + 1)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_top = -40.0
	hint.offset_bottom = -12.0
	hint.add_theme_font_size_override("font_size", 17)
	hint.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.9))
	panel.add_child(hint)


func _build_grid(panel: Control) -> void:
	var ox := 30.0
	var oy := 124.0

	for i in range(player.inv_capacity):
		var col: int = i % GRID_COLS
		var row: int = int(i / float(GRID_COLS))
		var cell := ColorRect.new()
		cell.color = Color(1, 1, 1, 0.06)
		cell.position = Vector2(ox + float(col) * STEP, oy + float(row) * STEP)
		cell.size = Vector2(CELL, CELL)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(cell)

	var disp: Array = []
	for idx in range(player.inv_entries.size()):
		var e: Dictionary = player.inv_entries[idx]
		disp.append({"label": String(e["label"]), "color": e["color"], "slots": int(e["slots"]), "index": idx})
	for t in ["light", "shells", "heavy"]:
		var count := player.ammo_count(t)
		if count > 0:
			disp.append({
				"label": "%s\n%d" % [WeaponDB.ammo_name(t), count],
				"color": Color(0.55, 0.78, 1.0),
				"slots": int(ceil(float(count) / 50.0)),
				"index": -1,
			})

	var col_i := 0
	var row_i := 0
	for d in disp:
		var s: int = int(d["slots"])
		if col_i + s > GRID_COLS:
			col_i = 0
			row_i += 1
		var w: float = float(s) * CELL + float(s - 1) * GAP
		var chip := Button.new()
		chip.focus_mode = Control.FOCUS_NONE
		chip.position = Vector2(ox + float(col_i) * STEP, oy + float(row_i) * STEP)
		chip.size = Vector2(w, CELL)
		chip.text = String(d["label"])
		chip.add_theme_font_size_override("font_size", 14)
		var col: Color = d["color"]
		chip.add_theme_color_override("font_color", col)
		_style_chip(chip, col)
		var idx: int = int(d["index"])
		if idx >= 0:
			chip.pressed.connect(_on_equip.bind(idx))
		else:
			chip.disabled = true
		panel.add_child(chip)
		col_i += s


func _build_equipment(panel: Control) -> void:
	var ox := 620.0
	var oy := 124.0

	_add_label(panel, "VYBAVENÉ ZBRANĚ", 19, Vector2(ox, oy), Vector2(340, 30), Color(0.9, 0.95, 1.0))
	oy += 34.0
	for i in range(player.weapons.size()):
		var nm: String = "—" if player.weapons[i] == "" else WeaponDB.name_of(player.weapons[i])
		var mark: String = "-> " if i == player.current_weapon else "     "
		var col := Color(1, 1, 1) if i == player.current_weapon else Color(0.85, 0.88, 0.95)
		_add_label(panel, "%s%d: %s" % [mark, i + 1, nm], 18, Vector2(ox, oy), Vector2(350, 28), col)
		oy += 30.0

	oy += 14.0
	_add_label(panel, "BRNĚNÍ", 19, Vector2(ox, oy), Vector2(340, 30), Color(0.9, 0.95, 1.0))
	oy += 34.0
	for slot in LootDB.ARMOR_SLOTS:
		var r: int = int(player.armor[slot])
		var txt: String = "%s: —" % LootDB.ARMOR_SLOT_NAMES[slot]
		var col := Color(0.65, 0.7, 0.78)
		if r >= 0:
			txt = "%s: %s" % [LootDB.ARMOR_SLOT_NAMES[slot], LootDB.rarity_name(r)]
			col = LootDB.rarity_color(r)
		_add_label(panel, txt, 18, Vector2(ox, oy), Vector2(350, 28), col)
		oy += 30.0

	oy += 14.0
	_add_label(panel, "NÁBOJE", 19, Vector2(ox, oy), Vector2(340, 30), Color(0.9, 0.95, 1.0))
	oy += 34.0
	for t in ["light", "shells", "heavy"]:
		_add_label(panel, "%s: %d" % [WeaponDB.ammo_name(t), player.ammo_count(t)], 18, Vector2(ox, oy), Vector2(350, 28), Color(0.8, 0.9, 1.0))
		oy += 30.0


func _style_chip(btn: Button, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, 1.0)
	sb.border_color = col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)


func _add_label(parent: Control, text: String, size: int, pos: Vector2, sz: Vector2, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)


func _on_equip(index: int) -> void:
	if player != null:
		player.equip_weapon_entry(index)
		refresh()


func _on_upgrade() -> void:
	if player != null:
		player.upgrade_capacity()
		refresh()