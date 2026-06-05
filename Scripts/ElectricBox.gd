extends Area3D

@onready var indicator: OmniLight3D = $IndicatorLight
@onready var audio_player: AudioStreamPlayer3D = $AudioStreamPlayer3D

var can_interact: bool = false
var is_active: bool = false

func _ready() -> void:
	add_to_group("interactable")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		can_interact = true
		_show_prompt(true)

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		can_interact = false
		_show_prompt(false)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interaccion") and can_interact and not is_active:
		activate()

func activate() -> void:
	is_active = true
	
	# a) Reproducir sonido
	_play_activation_sound()
	
	# Cambiar luz a verde
	indicator.light_color = Color.GREEN
	indicator.light_energy = 2.0
	
	# b) Actualizar UI
	_update_objective()
	
	# Iniciar tormenta
	_start_storm()
	
	_show_prompt(false)
	print("Electricidad restaurada")

func _show_prompt(display_prompt: bool) -> void:
	var ui: Node = get_tree().get_first_node_in_group("ui")
	if ui == null:
		return
	if display_prompt and not is_active:
		if ui.has_method("show_interaction_text_override"):
			ui.show_interaction_text_override("[E] Restaurar electricidad")
		elif ui.has_method("set_interaction_text"):
			ui.set_interaction_text("[E] Restaurar electricidad")
	else:
		if ui.has_method("clear_interaction_text_override"):
			ui.clear_interaction_text_override()
		elif ui.has_method("set_interaction_text"):
			ui.set_interaction_text("")


func _play_activation_sound() -> void:
	if audio_player.stream:
		audio_player.play()
	print("REPRODUCIENDO: Sonido de electricidad restaurada")

func _update_objective() -> void:
	var obj_system = get_tree().get_first_node_in_group("objective_system")
	if obj_system and obj_system.has_method("update_objective"):
		obj_system.update_objective("Realiza la primera ronda de vigilancia")
	else:
		print("OBJETIVO ACTUALIZADO: Realiza la primera ronda de vigilancia")

func _start_storm() -> void:
	var storm = get_tree().get_first_node_in_group("storm_system")
	if storm and storm.has_method("start_storm"):
		storm.start_storm()
	elif storm and storm.has_method("activate_storm"):
		storm.activate_storm()
	else:
		print("SISTEMA DE TORMENTA NO ENCONTRADO")
