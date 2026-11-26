class_name Crosshair
extends Node2D
## Zaměřovač sledující myš.


func _draw() -> void:
	var c := Color(1, 1, 1, 0.9)
	var shadow := Color(0, 0, 0, 0.55)
	draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 32, shadow, 4.0)
	draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 32, c, 2.0)
	for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(dir * 18.0, dir * 6.0, shadow, 4.0)
		draw_line(dir * 18.0, dir * 6.0, c, 2.0)
	draw_circle(Vector2.ZERO, 2.0, c)