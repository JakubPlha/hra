class_name Coin
extends Node2D
## Zlaťák, který vypadne z nepřítele. Přitahuje se k hráči a sám se sebere.

var value: int = 1

const MAGNET_RANGE := 120.0
const PICKUP_RANGE := 24.0

var _t: float = 0.0


func _ready() -> void:
	_t = randf() * 6.28
	global_position += Vector2(randf_range(-22, 22), randf_range(-22, 22))
	z_index = 3


func _process(delta: float) -> void:
	_t += delta
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null:
		var d: float = global_position.distance_to(player.global_position)
		if d < MAGNET_RANGE:
			global_position = global_position.lerp(player.global_position, clampf(9.0 * delta, 0.0, 1.0))
			if d < PICKUP_RANGE:
				if player.has_method("add_gold"):
					player.call("add_gold", value)
				queue_free()
				return
	queue_redraw()


func _draw() -> void:
	var bob: float = sin(_t * 4.0) * 2.0
	draw_circle(Vector2(0, bob), 9.0, Color(1.0, 0.85, 0.2))
	draw_circle(Vector2(0, bob), 9.0, Color(0.55, 0.4, 0.05), false, 2.0)
	draw_circle(Vector2(0, bob), 3.5, Color(1.0, 0.96, 0.65))