class_name HealthBar
extends Node2D
## Jednoduchý pruh života nad nepřítelem (nekreslí se, když je nepřítel v plném zdraví).

var ratio: float = 1.0
var bar_width: float = 46.0
var bar_height: float = 6.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var w := bar_width
	var h := bar_height
	var x := -w * 0.5
	draw_rect(Rect2(x - 1, -1, w + 2, h + 2), Color(0, 0, 0, 0.75))
	var fill := Color(0.9, 0.2, 0.2).lerp(Color(0.35, 1.0, 0.45), clampf(ratio, 0.0, 1.0))
	draw_rect(Rect2(x, 0, w * clampf(ratio, 0.0, 1.0), h), fill)