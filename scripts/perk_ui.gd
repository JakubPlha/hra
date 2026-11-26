class_name PerkUI
extends CanvasLayer
## Při level-upu nabídne 3 náhodné pasivní perky. Zvol klávesou 1-3 nebo klikem.

signal chosen(perk_id: String)

var _ids: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 60
	visible = false


func show_choices(ids: Array[String]) -> void:
	_ids = ids
	for c in get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var title := Label.new()
	title.text = "NOVÝ LEVEL!  Vyber si perk"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_right = 1.0
	title.offset_top = 120.0
	title.offset_bottom = 170.0
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("outline_size", 6)
	add_child(title)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 24)
	add_child(hbox)

	for i in range(_ids.size()):
		var perk := PerkDB.get_perk(_ids[i])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(320, 220)
		btn.text = "%d\n\n%s\n\n%s" % [i + 1, perk.name, perk.desc]
		btn.add_theme_font_size_override("font_size", 22)
		btn.pressed.connect(_pick.bind(i))
		hbox.add_child(btn)

	var hint := Label.new()
	hint.text = "stiskni 1, 2 nebo 3"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_top = -120.0
	hint.offset_bottom = -80.0
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.9))
	add_child(hint)

	visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("weapon_1"):
		_pick(0)
	elif event.is_action_pressed("weapon_2"):
		_pick(1)
	elif event.is_action_pressed("weapon_3"):
		_pick(2)


func _pick(index: int) -> void:
	if not visible or index < 0 or index >= _ids.size():
		return
	var id: String = _ids[index]
	visible = false
	for c in get_children():
		c.queue_free()
	chosen.emit(id)