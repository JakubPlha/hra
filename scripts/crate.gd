class_name Crate
extends Interactable
## Náhodně vygenerovaná bedna v místnosti. Každá má kategorii a vzácnost.
## Otevřeš ji klávesou E za zlato – roztočí se ruleta s předměty z bedny.

const TEXTURES := {
	0: preload("res://assets/generated/crate_common.png"),
	1: preload("res://assets/generated/crate_rare.png"),
	2: preload("res://assets/generated/crate_epic.png"),
	3: preload("res://assets/generated/crate_legendary.png"),
}

var category: String = "gun"
var rarity: int = 0

var _t: float = 0.0


func _ready() -> void:
	super._ready()
	z_index = 1
	var spr := Sprite2D.new()
	spr.texture = TEXTURES[clampi(rarity, 0, 3)]
	spr.scale = Vector2(0.55, 0.55)
	add_child(spr)


func can_interact() -> bool:
	return true


func category_name() -> String:
	return String(LootDB.CATEGORY_NAMES.get(category, category))


func price() -> int:
	return LootDB.price(rarity)


func get_prompt() -> String:
	return "Otevřít: %s %s  (%d zlata)" % [LootDB.rarity_name(rarity), category_name(), price()]


func interact(_player: Node2D) -> void:
	var game := get_tree().current_scene
	if game != null and game.has_method("try_open_crate"):
		game.call("try_open_crate", self)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var col: Color = LootDB.rarity_color(rarity)
	var pulse: float = 0.5 + 0.5 * sin(_t * 3.0)
	draw_circle(Vector2.ZERO, 34.0, Color(col.r, col.g, col.b, 0.10 + 0.10 * pulse))
	_draw_category_icon(Vector2(0, -40.0), col)


func _draw_category_icon(c: Vector2, col: Color) -> void:
	var dark := Color(0, 0, 0, 0.75)
	match category:
		"melee":
			draw_line(c + Vector2(0, 12), c + Vector2(0, -12), dark, 8.0)
			draw_line(c + Vector2(0, 12), c + Vector2(0, -12), col, 5.0)
			draw_line(c + Vector2(-9, 6), c + Vector2(9, 6), dark, 7.0)
			draw_line(c + Vector2(-9, 6), c + Vector2(9, 6), col, 4.0)
		"gun":
			draw_rect(Rect2(c + Vector2(-12, -3), Vector2(24, 7)), dark)
			draw_rect(Rect2(c + Vector2(-11, -2), Vector2(22, 5)), col)
			draw_rect(Rect2(c + Vector2(-6, 3), Vector2(6, 8)), col)
		_:
			var pts := PackedVector2Array([
				c + Vector2(0, -14), c + Vector2(12, -8), c + Vector2(9, 10),
				c + Vector2(0, 15), c + Vector2(-9, 10), c + Vector2(-12, -8),
			])
			draw_colored_polygon(pts, dark)
			var inner := PackedVector2Array()
			for p in pts:
				inner.append(c + (p - c) * 0.70)
			draw_colored_polygon(inner, col)