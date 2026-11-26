class_name Interactable
extends Node2D
## Společný základ pro objekty, se kterými hráč interaguje klávesou E.

func _ready() -> void:
	add_to_group("interactable")


func can_interact() -> bool:
	return true


func get_prompt() -> String:
	return "Interagovat"


func interact(_player: Node2D) -> void:
	pass