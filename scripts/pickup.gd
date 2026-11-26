class_name Pickup
extends Interactable
## Zbraň ležící na mapě. Sebere se klávesou E.

var weapon_id: String = "pistol"
var _t: float = 0.0


func _ready() -> void:
	super._ready()
	z_index = 2


func can_interact() -> bool:
	return true


func get_prompt() -> String:
	return "Sebrat: " + WeaponDB.name_of(weapon_id)


func interact(player: Node2D) -> void:
	var p := player as Player
	if p != null:
		p.pickup_weapon(weapon_id)
	var game := get_tree().current_scene
	if game != null and game.has_method("show_toast"):
		game.call("show_toast", "Sebráno: " + WeaponDB.name_of(weapon_id), WeaponDB.color_of(weapon_id))
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var col: Color = WeaponDB.color_of(weapon_id)
	var bob: float = sin(_t * 2.5) * 4.0
	var c := Vector2(0, bob)
	# záře
	draw_circle(c, 24.0, Color(col.r, col.g, col.b, 0.12))
	draw_circle(c, 16.0, Color(col.r, col.g, col.b, 0.25))
	# ikona zbraně
	_draw_icon(c, col)


func _draw_icon(c: Vector2, col: Color) -> void:
	var dark := Color(0.05, 0.05, 0.08, 0.95)
	var icon: String = WeaponDB.get_weapon(weapon_id)["icon"]
	match icon:
		"pistol":
			draw_rect(Rect2(c + Vector2(-9, -3), Vector2(19, 6)), dark)
			draw_rect(Rect2(c + Vector2(-8, -2), Vector2(17, 4)), col)
			draw_rect(Rect2(c + Vector2(-6, 2), Vector2(5, 8)), col)
		"smg":
			draw_rect(Rect2(c + Vector2(-12, -3), Vector2(25, 7)), dark)
			draw_rect(Rect2(c + Vector2(-11, -2), Vector2(23, 5)), col)
			draw_rect(Rect2(c + Vector2(-6, 3), Vector2(6, 8)), col)
		"shotgun":
			draw_rect(Rect2(c + Vector2(-15, -3), Vector2(30, 6)), dark)
			draw_rect(Rect2(c + Vector2(-14, -2), Vector2(28, 4)), col)
			draw_rect(Rect2(c + Vector2(-14, 2), Vector2(12, 4)), col)
		"sniper":
			draw_rect(Rect2(c + Vector2(-17, -2), Vector2(34, 5)), dark)
			draw_rect(Rect2(c + Vector2(-16, -1), Vector2(32, 3)), col)
			draw_rect(Rect2(c + Vector2(-6, -8), Vector2(10, 5)), col)
		_:
			draw_line(c + Vector2(-4, 12), c + Vector2(2, -8), dark, 6.0)
			draw_line(c + Vector2(-4, 12), c + Vector2(2, -8), col, 3.0)
			draw_line(c + Vector2(2, -8), c + Vector2(-8, 2), dark, 6.0)
			draw_line(c + Vector2(2, -8), c + Vector2(-8, 2), col, 3.0)