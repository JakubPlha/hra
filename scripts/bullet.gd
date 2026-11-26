class_name Bullet
extends Area2D
## Projektil vystřelený hráčem. Letí daným směrem, zasáhne nepřítele nebo zeď.

var direction: Vector2 = Vector2.RIGHT
var speed: float = 900.0
var damage: float = 1.0
var pierce: int = 0
var max_distance: float = 2000.0
var bullet_color: Color = Color(1.0, 0.9, 0.4)

var _travelled: float = 0.0
var _hit: Array[Enemy] = []


func setup(start_pos: Vector2, dir: Vector2, p_speed: float, p_damage: float, p_pierce: int, p_color: Color = Color(1.0, 0.9, 0.4)) -> void:
	global_position = start_pos
	direction = dir.normalized()
	speed = p_speed
	damage = p_damage
	pierce = p_pierce
	bullet_color = p_color
	rotation = direction.angle()


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	var step: float = speed * delta
	global_position += direction * step
	_travelled += step
	if _travelled >= max_distance:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	var enemy := body as Enemy
	if enemy != null:
		if enemy in _hit:
			return
		_hit.append(enemy)
		enemy.take_damage(damage, direction)
		if pierce > 0:
			pierce -= 1
		else:
			queue_free()
	else:
		# Zeď nebo jiná překážka.
		queue_free()


func _draw() -> void:
	draw_line(Vector2(-9, 0), Vector2(4, 0), Color(bullet_color.r, bullet_color.g, bullet_color.b, 0.55), 2.0)
	draw_rect(Rect2(-4, -1.5, 9, 3.0), bullet_color)
	draw_circle(Vector2(3, 0), 3.0, Color(1, 1, 1, 0.85))