class_name MeleeSwing
extends Node2D
## Krátký vizuální efekt seknutí/body nožem. Vymaže se sám.

var radius: float = 48.0
var arc: float = 1.4

var _t: float = 0.0
var _life: float = 0.16


func _process(delta: float) -> void:
	_t += delta
	if _t >= _life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k: float = clampf(_t / _life, 0.0, 1.0)
	var alpha: float = (1.0 - k) * 0.9
	var ang: float = -arc * 0.5 + arc * k
	var col := Color(1, 1, 1, alpha)
	var tip := Vector2.RIGHT.rotated(ang) * radius
	draw_line(Vector2.ZERO, tip, col, 5.0)
	draw_circle(tip, 4.0, Color(1, 1, 1, alpha * 0.8))