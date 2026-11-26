class_name Crate
extends Interactable
## Bedna, kterou hráč otevře klávesou E. Spustí ruletu se zbraněmi (jako v Counter-Strike).

var opened: bool = false
var pool_tier: int = 0

var _t: float = 0.0


func _ready() -> void:
	super._ready()
	z_index = 1


func can_interact() -> bool:
	return not opened


func get_prompt() -> String:
	return "Otevřít bednu"


func interact(_player: Node2D) -> void:
	if opened:
		return
	opened = true
	var game := get_tree().current_scene
	if game != null and game.has_method("open_case"):
		game.call("open_case", pool_tier)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var w := 48.0
	var h := 36.0
	var body := Color(0.45, 0.30, 0.14) if not opened else Color(0.28, 0.20, 0.11)
	var edge := Color(0.18, 0.11, 0.05)
	draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), body)
	draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), edge, false, 3.0)
	draw_line(Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0), edge, 3.0)
	draw_line(Vector2(0, -h * 0.5), Vector2(0, h * 0.5), edge, 2.0)
	if not opened:
		var glow: float = 0.4 + 0.6 * (0.5 + 0.5 * sin(_t * 4.0))
		draw_circle(Vector2(0, -h * 0.5 - 14), 5.0, Color(1.0, 0.9, 0.3, glow))