class_name ShopUI
extends CanvasLayer
## Obchod: za zlato koupíš bednu určité kategorie a vzácnosti.

signal buy_requested(category: String, crate_rarity: int)

var _gold_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 45
	_build()
	visible = false


func open(gold: int) -> void:
	set_gold(gold)
	visible = true


func close() -> void:
	visible = false


func set_gold(gold: int) -> void:
	if _gold_label != null:
		_gold_label.text = "ZLATO: %d" % gold


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := Control.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -430.0
	panel.offset_right = 430.0
	panel.offset_top = -230.0
	panel.offset_bottom = 230.0
	add_child(panel)

	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.09, 0.14, 0.99)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(bg)

	var title := Label.new()
	title.text = "OBCHOD S BEDNAMI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_right = 1.0
	title.offset_top = 14.0
	title.offset_bottom = 52.0
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	panel.add_child(title)

	_gold_label = Label.new()
	_gold_label.text = "ZLATO: 0"
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_label.anchor_right = 1.0
	_gold_label.offset_top = 52.0
	_gold_label.offset_bottom = 84.0
	_gold_label.add_theme_font_size_override("font_size", 22)
	panel.add_child(_gold_label)

	var y := 104.0
	for cat in LootDB.CATEGORIES:
		var name_label := Label.new()
		name_label.text = String(LootDB.CATEGORY_NAMES[cat])
		name_label.position = Vector2(30, y + 8.0)
		name_label.size = Vector2(230, 40)
		name_label.add_theme_font_size_override("font_size", 20)
		panel.add_child(name_label)

		var x := 270.0
		for r in range(4):
			var btn := Button.new()
			btn.focus_mode = Control.FOCUS_NONE
			btn.position = Vector2(x, y)
			btn.size = Vector2(130, 46)
			btn.text = "%s\n%d zl" % [LootDB.rarity_name(r), LootDB.price(r)]
			btn.add_theme_font_size_override("font_size", 15)
			btn.add_theme_color_override("font_color", LootDB.rarity_color(r))
			btn.pressed.connect(_on_buy.bind(cat, r))
			panel.add_child(btn)
			x += 138.0
		y += 62.0

	var hint := Label.new()
	hint.text = "B nebo Esc = zavřít"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_top = -42.0
	hint.offset_bottom = -14.0
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.85))
	panel.add_child(hint)


func _on_buy(category: String, crate_rarity: int) -> void:
	buy_requested.emit(category, crate_rarity)