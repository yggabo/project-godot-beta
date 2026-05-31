class_name Key
extends Area3D

static var has_key: bool = false

func interact() -> void:
	has_key = true
	queue_free()

func get_interaction_text() -> String:
	return "Recoger llave"
