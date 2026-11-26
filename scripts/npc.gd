class_name QuestNpc
extends Interactable
## Postava v místnosti. Dá hráči úkol (vyčistit místnost). Každá postava jen jednou.

var room_index: int = 0

var _t: float = 0.0


func can_interact() -> bool:
	var game := get_tree().current_scene
	if game == null or not game.has_method("room_quest_available"):
		return true
	return bool(game.call("room_quest_available", room_index))


func get_prompt() -> String:
	return "Přijmout úkol (vyčistit místnost)"


func interact(_player: Node2D) -> void:
	var game := get_tree().current_scene
	if game != null and game.has_method("accept_room_quest"):
		game.call("accept_room_quest", room_index)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var avail: bool = can_interact()
	if not avail:
		draw_circle(Vector2(0, -74), 6.0, Color(0.4, 0.8, 1.0, 0.6))
		return
	var y: float = -74.0 + sin(_t * 3.0) * 5.0
	draw_circle(Vector2(0, y), 15.0, Color(0, 0, 0, 0.55))
	var col := Color(1.0, 0.88, 0.2)
	draw_rect(Rect2(-3.5, y - 11, 7, 14), col)
	draw_circle(Vector2(0, y + 8), 3.8, col)