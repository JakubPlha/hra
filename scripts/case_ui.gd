class_name CaseUI
extends CanvasLayer
## Ruleta na otevírání beden ve stylu Counter-Strike.
## open(items, winner); po dojetí vyšle finished(winner).

signal finished(winner: Dictionary)

const ITEM_W := 132.0
const STEP := 138.0
const ITEM_COUNT := 60
const WINNER_INDEX := 56
const CLIP_W := 780.0
const SPIN_TIME := 3.2
const RESULT_TIME := 1.3

var _strip: Control
var _result_label: Label
var _winner: Dictionary = {}

var _phase: int = 0
var _anim_t: float = 0.0
var _from_x: float = 0.0
var _to_x: float = 0.0
var _timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_build()
	visible = false


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := Control.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -410.0
	panel.offset_right = 410.0
	panel.offset_top = -170.0
	panel.offset_bottom = 170.0
	add_child(panel)

	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.12, 0.98)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(bg)

	var title := Label.new()
	title.text = "OTEVÍRÁNÍ BEDNY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_right = 1.0
	title.offset_top = 12.0
	title.offset_bottom = 50.0
	title.add_theme_font_size_override("font_size", 26)
	panel.add_child(title)

	var clip := Control.new()
	clip.clip_contents = true
	clip.position = Vector2(20, 60)
	clip.size = Vector2(CLIP_W, 170)
	panel.add_child(clip)

	_strip = Control.new()
	clip.add_child(_strip)

	var marker := ColorRect.new()
	marker.color = Color(1.0, 0.85, 0.2)
	marker.position = Vector2(20 + CLIP_W * 0.5 - 3.0, 54.0)
	marker.size = Vector2(6, 182)
	panel.add_child(marker)

	_result_label = Label.new()
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.anchor_right = 1.0
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.offset_left = 20.0
	_result_label.offset_right = -20.0
	_result_label.offset_top = 246.0
	_result_label.offset_bottom = 320.0
	_result_label.add_theme_font_size_override("font_size", 24)
	panel.add_child(_result_label)


func open(items: Array, winner: Dictionary) -> void:
	_winner = winner
	_result_label.text = "točí se..."
	_result_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))

	for c in _strip.get_children():
		c.queue_free()

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(ITEM_COUNT):
		var item: Dictionary = winner if i == WINNER_INDEX else items[rng.randi_range(0, items.size() - 1)]
		_strip.add_child(_make_item(item, i))

	_to_x = CLIP_W * 0.5 - (float(WINNER_INDEX) * STEP + ITEM_W * 0.5)
	_from_x = 200.0
	_strip.position = Vector2(_from_x, 0)
	_anim_t = 0.0
	_phase = 1
	visible = true


func _process(delta: float) -> void:
	if _phase == 1:
		_anim_t += delta
		var k: float = clampf(_anim_t / SPIN_TIME, 0.0, 1.0)
		var e: float = 1.0 - pow(1.0 - k, 5.0)
		_strip.position.x = lerpf(_from_x, _to_x, e)
		if k >= 1.0:
			_phase = 2
			_timer = RESULT_TIME
			_result_label.text = "VYHRÁL JSI:  " + String(_winner.get("name", "?"))
			_result_label.add_theme_color_override("font_color", _winner.get("color", Color.WHITE))
	elif _phase == 2:
		_timer -= delta
		if _timer <= 0.0:
			_phase = 0
			visible = false
			finished.emit(_winner)


func _make_item(item: Dictionary, index: int) -> Control:
	var box := Control.new()
	box.position = Vector2(float(index) * STEP, 0)
	box.size = Vector2(ITEM_W, 170)

	var col: Color = item.get("color", Color.WHITE)
	var bg := ColorRect.new()
	bg.color = Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, 1.0)
	bg.size = Vector2(ITEM_W, 170)
	box.add_child(bg)

	var border := ColorRect.new()
	border.color = Color(col.r, col.g, col.b, 0.95)
	border.size = Vector2(ITEM_W, 7)
	box.add_child(border)

	var lbl := Label.new()
	lbl.text = String(item.get("name", "?"))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size = Vector2(ITEM_W, 170)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", col)
	box.add_child(lbl)
	return box