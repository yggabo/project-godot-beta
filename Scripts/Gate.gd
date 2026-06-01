class_name Gate
extends StaticBody3D

static var gate_opened: bool = false
@export var open_offset: Vector3 = Vector3(-9.5, 0, 0)
@export var open_speed: float = 3.0

var is_open: bool = false
var target_position: Vector3
var initial_position: Vector3

func _ready() -> void:
	initial_position = position
	target_position = initial_position

func _process(delta: float) -> void:
	position = position.lerp(target_position, open_speed * delta)

func interact() -> void:
	if not is_open and not Key.has_key:
		var player = get_tree().get_first_node_in_group("player")
		if player:
			player.show_dialogue("Necesitas una llave.")
		return
		
	is_open = !is_open
	Gate.gate_opened = is_open
	target_position = initial_position + (open_offset if is_open else Vector3.ZERO)

func get_interaction_text() -> String:
	if not is_open and not Key.has_key:
		return "Portón bloqueado (Necesitas la llave)"
	return "Cerrar portón" if is_open else "Abrir portón"
