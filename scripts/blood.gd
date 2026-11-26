class_name Blood
extends Node2D
## Trvalá krvavá skvrna, která zůstane na zemi po zabití nepřítele.

var _dots: Array = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x * 7919.0 + global_position.y * 104729.0)
	var n: int = rng.randi_range(7, 13)
	for i in range(n):
		var off := Vector2(rng.randf_range(-28, 28), rng.randf_range(-28, 28))
		_dots.append({
			"pos": off,
			"r": rng.randf_range(3.0, 9.0),
			"col": Color(0.55, 0.03, 0.06, rng.randf_range(0.55, 0.9)),
		})
	queue_redraw()


func _draw() -> void:
	for d in _dots:
		draw_circle(d.pos, d.r, d.col)