extends Area3D
class_name BodegaSwitch

signal light_turned_off(bodega_index: int)

@export var bodega_index: int
@export var light_node_path: NodePath = NodePath("Light")

var player_in_area: Node = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _process(_delta: float) -> void:
	if player_in_area and Input.is_action_just_pressed("interaccion"):
		_toggle_light()

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		player_in_area = body
		body.show_dialogue("[E] Apagar luz")

func _on_body_exited(body: Node) -> void:
	if body == player_in_area:
		player_in_area = null

func _toggle_light() -> void:
	var light = get_parent().get_node_or_null(light_node_path)
	if light and light is Light3D and light.enabled:
		light.enabled = false
		
		emit_signal("light_turned_off", bodega_index)
		if player_in_area:
			player_in_area.show_dialogue("Luz apagada")
