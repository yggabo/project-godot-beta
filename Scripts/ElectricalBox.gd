class_name ElectricalBox
extends Area3D

## Caja eléctrica interactuable en la parte trasera del edificio.
## Se activa con la tecla [E] para restaurar la electricidad.

signal activated
signal electricity_restored  # Nueva señal para activar la tormenta
signal objective_updated

@export var interaction_prompt: String = "[E] Activar electricidad"
@export var player_detected: bool = false

var is_activated: bool = false
var player: Node3D
var interaction_label: Label3D

# Referencia al audio
var electrical_sound: AudioStreamPlayer

func _ready() -> void:
	# Configurar colisión para detección
	collision_layer = 1
	collision_mask = 2  # Layer 2 para el jugador
	
	# Crear geometría visual de la caja
	_create_box_geometry()
	
	# Crear etiqueta de interacción flotante
	_create_interaction_label()
	
	# Conectar señales
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	# Crear audio de electricidad
	_setup_electrical_audio()

func _create_box_geometry() -> void:
	# Cuerpo principal de la caja (panel)
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(0.6, 0.8, 0.1)
	
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = box_mesh
	mesh_instance.name = "BoxMesh"
	
	# Material gris metálico
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.3, 0.35)
	material.metallic = 0.8
	material.roughness = 0.4
	mesh_instance.material_override = material
	
	add_child(mesh_instance)
	
	# Marco de la caja
	var frame_mesh = BoxMesh.new()
	frame_mesh.size = Vector3(0.65, 0.85, 0.08)
	var frame_instance = MeshInstance3D.new()
	frame_instance.mesh = frame_mesh
	frame_instance.position = Vector3(0, 0, -0.02)
	var frame_material = StandardMaterial3D.new()
	frame_material.albedo_color = Color(0.2, 0.2, 0.2)
	frame_material.metallic = 0.9
	frame_instance.material_override = frame_material
	add_child(frame_instance)
	
	# Palanca de开关 (switch) - indicador visual
	var switch = BoxMesh.new()
	switch.size = Vector3(0.08, 0.15, 0.02)
	var switch_mesh = MeshInstance3D.new()
	switch_mesh.mesh = switch
	switch_mesh.name = "Switch"
	switch_mesh.position = Vector3(0, 0.1, 0.06)
	var switch_material = StandardMaterial3D.new()
	switch_material.albedo_color = Color(0.8, 0.2, 0.2)  # Rojo (apagado)
	switch_mesh.material_override = switch_material
	add_child(switch_mesh)
	
	# Luz indicadora
	var indicator = SphereMesh.new()
	indicator.radius = 0.03
	indicator.height = 0.06
	var indicator_mesh = MeshInstance3D.new()
	indicator_mesh.mesh = indicator
	indicator_mesh.name = "IndicatorLight"
	indicator_mesh.position = Vector3(0.15, 0.25, 0.06)
	var indicator_material = StandardMaterial3D.new()
	indicator_material.albedo_color = Color(0.8, 0.2, 0.2)  # Rojo (apagado)
	indicator_material.emission_enabled = true
	indicator_mesh.material_override = indicator_material
	add_child(indicator_mesh)
	
	# CollisionShape3D para Area3D
	var collision_shape = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(0.7, 0.9, 0.2)
	collision_shape.shape = box_shape
	add_child(collision_shape)

func _create_interaction_label() -> void:
	interaction_label = Label3D.new()
	interaction_label.name = "InteractionLabel"
	interaction_label.text = interaction_prompt
	interaction_label.font_size = 20
	interaction_label.pixel_size = 0.005
	interaction_label.modulate = Color(1, 1, 0.8, 0)  # Invisible inicialmente
	interaction_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	interaction_label.position = Vector3(0, 0.8, 0)
	interaction_label.always_on_top = true
	add_child(interaction_label)

func _setup_electrical_audio() -> void:
	electrical_sound = AudioStreamPlayer.new()
	electrical_sound.bus = "Master"
	add_child(electrical_sound)
	
	# Crear sonido de electricidad restaurada (zumbido eléctrico)
	var sample_rate = 44100
	var duration = 3.0  # Duración del sonido
	var samples = int(sample_rate * duration)
	var audio_data = AudioStreamWAV.new()
	
	var data = []
	var frequency = 60.0  # Frecuencia base del zumbido eléctrico
	
	for i in range(samples):
		var t = float(i) / sample_rate
		
		# Zumbido eléctrico con armónicos
		var wave = 0.0
		wave += sin(t * frequency * 2.0 * PI) * 0.4  # Fundamental
		wave += sin(t * frequency * 4.0 * PI) * 0.2  # 2do armónico
		wave += sin(t * frequency * 6.0 * PI) * 0.1  # 3er armónico
		wave += sin(t * frequency * 8.0 * PI) * 0.05  # 4to armónico
		
		# Chispas eléctricas (ruido intermitente)
		var spark = 0.0
		if randf() > 0.97:
			spark = randf_range(-1.0, 1.0) * 0.6
		elif randf() > 0.95:
			spark = sin(t * 2000.0 * PI) * 0.3
		
		# Fade in y fade out
		var envelope = 1.0
		if t < 0.2:
			envelope = t / 0.2
		elif t > duration - 0.5:
			envelope = (duration - t) / 0.5
		
		var sample = (wave + spark) * envelope * 0.25
		sample = clamp(sample, -1.0, 1.0)
		var int_sample = int(sample * 32767)
		data.append(int_sample & 0xFF)
		data.append((int_sample >> 8) & 0xFF)
	
	audio_data.data = PackedByteArray(data)
	audio_data.format = AudioStreamWAV.FORMAT_16_BITS
	audio_data.stereo = false
	audio_data.mix_rate = sample_rate
	
	electrical_sound.stream = audio_data

func _on_body_entered(body: Node) -> void:
	if is_activated: return
	if body.is_in_group("player"):
		player_detected = true
		player = body
		# Mostrar mensaje de interacción
		_show_interaction_prompt()

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		player_detected = false
		player = null
		# Ocultar mensaje
		_hide_interaction_prompt()

func _show_interaction_prompt() -> void:
	interaction_label.modulate = Color(1, 1, 0.8, 1)

func _hide_interaction_prompt() -> void:
	interaction_label.modulate = Color(1, 1, 0.8, 0)

func _process(_delta: float) -> void:
	if player_detected and not is_activated:
		# Detectar input de interacción
		if Input.is_action_just_pressed("interact"):
			_activate_box()

func _activate_box() -> void:
	if is_activated: return
	
	is_activated = true
	GlobalProgress.electricity_activated = true
	
	# Reproducir sonido de electricidad
	if electrical_sound:
		electrical_sound.play()
	
	# Actualizar indicador visual a verde
	_update_indicator(true)
	
	# Ocultar prompt de interacción
	_hide_interaction_prompt()
	
	# Mostrar diálogo
	if player and player.has_method("show_dialogue"):
		player.show_dialogue("¡La electricidad ha vuelto! El sistema está operativos...")
	
	# Actualizar objetivo UI
	_update_objective_ui()
	
	# Emitir señal para activar tormenta
	activated.emit()
	electricity_restored.emit()
	
	# Iniciar la tormenta tras breve delay
	await get_tree().create_timer(1.5).timeout
	_trigger_storm_system()
	
	# Log
	print("[ElectricalBox] Electricidad activada por jugador")

func _trigger_storm_system() -> void:
	# Buscar el manager de tormenta en la escena
	var storm_manager = get_tree().get_first_node_in_group("storm_manager")
	if storm_manager and storm_manager.has_method("activate_storm"):
		storm_manager.activate_storm()
		print("[ElectricalBox] Sistema de tormenta activado")
	else:
		# Crear sistema de tormenta dinámicamente si no existe
		_create_storm_system()
		print("[ElectricalBox] Sistema de tormenta creado dinámicamente")

func _create_storm_system() -> void:
	# Crear nodo padre para el sistema de tormenta
	var storm_node = Node3D.new()
	storm_node.name = "StormManager"
	storm_node.add_to_group("storm_manager")
	get_tree().root.add_child(storm_node)
	
	# Crear y añadir script de tormenta
	var storm_script = StormManager.new()
	storm_node.set_script(storm_script)
	
	# Iniciar la tormenta
	storm_script.activate_storm()

func _update_indicator(is_on: bool) -> void:
	var indicator = get_node_or_null("IndicatorLight")
	var switch = get_node_or_null("Switch")
	
	if indicator:
		var material = indicator.get_surface_override_material(0) as StandardMaterial3D
		if not material:
			material = StandardMaterial3D.new()
			indicator.material_override = material
		if is_on:
			material.albedo_color = Color(0.2, 0.9, 0.2)  # Verde (encendido)
			material.emission = Color(0.2, 0.9, 0.2)
			material.emission_enabled = true
		else:
			material.albedo_color = Color(0.9, 0.2, 0.2)  # Rojo (apagado)
	
	if switch:
		var material = switch.get_surface_override_material(0) as StandardMaterial3D
		if not material:
			material = StandardMaterial3D.new()
			switch.material_override = material
		material.albedo_color = Color(0.2, 0.9, 0.2) if is_on else Color(0.8, 0.2, 0.2)

func _update_objective_ui() -> void:
	var objective_ui = get_tree().get_first_node_in_group("objective_ui")
	if objective_ui and objective_ui.has_method("update_objective"):
		objective_ui.update_objective("Realiza la primera ronda de vigilancia")
