class_name StormSystem
extends Node3D

@onready var rain_particles: GPUParticles3D = $RainParticles
@onready var lightning_light: DirectionalLight3D = $LightningLight
@onready var audio_thunder: AudioStreamPlayer = $AudioThunder

var is_storming: bool = false
var market_lights: Array = []

func _ready() -> void:
	add_to_group("storm_system")
	rain_particles.emitting = false
	lightning_light.visible = false
	
	# Buscar luces del mercado
	market_lights = get_tree().get_nodes_in_group("market_light")
	for light in market_lights:
		light.visible = false

func start_storm() -> void:
	if is_storming: return
	is_storming = true
	
	# 1. Activar Lluvia
	rain_particles.emitting = true
	
	# 2. Oscurecer Ambiente
	_darken_environment()
	
	# 3. Iniciar secuencia de relámpagos
	_lightning_loop()
	
	# 4. Activar luces tenues del mercado
	_activate_market_lights()

func _darken_environment() -> void:
	var world_env = get_tree().get_first_node_in_group("world_env")
	if world_env:
		var env = world_env.environment
		var tween = create_tween()
		tween.tween_property(env, "ambient_light_energy", 0.1, 3.0)
		tween.parallel().tween_property(env, "background_energy_multiplier", 0.1, 3.0)

func _lightning_loop() -> void:
	while is_storming:
		await get_tree().create_timer(randf_range(5.0, 15.0)).timeout
		_trigger_lightning()

func _trigger_lightning() -> void:
	lightning_light.visible = true
	lightning_light.light_energy = 5.0
	await get_tree().create_timer(0.1).timeout
	lightning_light.light_energy = 1.0
	await get_tree().create_timer(0.05).timeout
	lightning_light.light_energy = 4.0
	await get_tree().create_timer(0.1).timeout
	lightning_light.visible = false
	
	await get_tree().create_timer(randf_range(0.5, 2.0)).timeout
	audio_thunder.play()

func _activate_market_lights() -> void:
	for light in market_lights:
		light.visible = true
		light.light_energy = 0.5
		_flicker_light(light)

func _flicker_light(light: OmniLight3D) -> void:
	while is_storming:
		await get_tree().create_timer(randf_range(0.1, 2.0)).timeout
		if randf() > 0.7:
			var prev_energy = light.light_energy
			light.light_energy = randf_range(0.1, 0.3)
			await get_tree().create_timer(0.1).timeout
			light.light_energy = prev_energy


## Sistema de tormenta que se activa tras interactuar con la caja eléctrica.
## Controla: lluvia (GPUParticles3D), relámpagos, truenos y oscurecimiento del ambiente.

signal storm_activated
signal storm_deactivated

# === CONFIGURACIÓN DE LLUVIA ===
@export var rain_amount: int = 5000  # Número de partículas
@export var rain_area_width: float = 80.0
@export var rain_area_length: float = 80.0
@export var rain_height: float = 30.0
@export var rain_speed_min: float = 15.0
@export var rain_speed_max: float = 25.0

# === CONFIGURACIÓN DE RELÁMPAGOS ===
@export var lightning_interval_min: float = 3.0
@export var lightning_interval_max: float = 8.0
@export var lightning_duration: float = 0.2
@export var lightning_intensity: float = 2.0

# === REFERENCIAS ===
var rain_particles: GPUParticles3D
var rain_emission_shape: BoxShape3D
var directional_light: DirectionalLight3D
var ambient_light: WorldEnvironment
var lightning_light: OmniLight3D
var audio_rain: AudioStreamPlayer
var audio_thunder: AudioStreamPlayer

# === ESTADO ===
var is_storm_active: bool = false
var original_ambient_energy: float = 0.5
var original_sun_energy: float = 1.0
var original_env_background_color: Color = Color(0.5, 0.6, 0.8)
var lightning_timer: float = 0.0
var next_lightning_time: float = 5.0
var is_lightning_active: bool = false

func _ready() -> void:
	_setup_storm_system()
	
	# Iniciar timer de relámpagos
	next_lightning_time = randf_range(lightning_interval_min, lightning_interval_max)

func _setup_storm_system() -> void:
	# Crear sistema de lluvia
	_create_rain_system()
	
	# Crear luz de relámpago
	_create_lightning_light()
	
	# Crear audio de lluvia
	_create_rain_audio()
	
	# Crear audio de truenos
	_create_thunder_audio()
	
	# Guardar configuración original de iluminación
	_save_original_lighting()

func _create_rain_system() -> void:
	# Crear partículas de lluvia
	rain_particles = GPUParticles3D.new()
	rain_particles.name = "RainParticles"
	rain_particles.amount = rain_amount
	rain_particles.lifetime = 2.0
	rain_particles.explosiveness = 0.0
	rain_particles.randomness = 0.1
	rain_particles.fixed_fps = 60
	rain_particles.visibility_aabb = AABB(
		Vector3(-rain_area_width/2, -5, -rain_area_length/2),
		Vector3(rain_area_width, rain_height + 10, rain_area_length)
	)
	
	# Crear forma de emisión
	var emission_box = BoxShape3D.new()
	emission_box.size = Vector3(rain_area_width, 1.0, rain_area_length)
	
	var emission_shape = CollisionShape3D.new()
	emission_shape.name = "EmissionShape"
	emission_shape.shape = emission_box
	emission_shape.position = Vector3(0, rain_height, 0)
	
	# Crear material para las partículas de lluvia
	var rain_material = ParticleProcessMaterial.new()
	rain_material.direction = Vector3(0.1, -1, 0.1)  # Ligeramente oblicuo
	rain_material.spread = 5.0
	rain_material.initial_velocity_min = rain_speed_min
	rain_material.initial_velocity_max = rain_speed_max
	rain_material.gravity = Vector3(0.1, -20, 0.1)
	rain_material.scale_min = 0.05
	rain_material.scale_max = 0.1
	rain_material.alpha_curve = preload("res://Assets/rain_fade.tres") if ResourceLoader.exists("res://Assets/rain_fade.tres") else null
	
	# Color azulado para la lluvia
	rain_material.color = Color(0.7, 0.8, 1.0, 0.6)
	
	rain_particles.process_material = rain_material
	
	# Crear geometría visual
	var rain_mesh = BoxMesh.new()
	rain_mesh.size = Vector3(0.02, 0.2, 0.02)
	rain_particles.draw_passes = 1
	rain_particles.draw_pass_0 = rain_mesh
	
	rain_particles.add_child(emission_shape)
	rain_particles.emission_shape = 2  # EMISSION_SHAPE_BOX
	rain_particles.emission_shape_offset = Vector3(0, rain_height, 0)
	
	# Desactivar inicialmente
	rain_particles.emitting = false
	
	add_child(rain_particles)

func _create_lightning_light() -> void:
	lightning_light = OmniLight3D.new()
	lightning_light.name = "LightningLight"
	lightning_light.light_color = Color(0.9, 0.95, 1.0)
	lightning_light.light_energy = 0.0
	lightning_light.omni_range = 100.0
	lightning_light.omni_attenuation = 0.5
	lightning_light.shadow_enabled = false
	lightning_light.position = Vector3(0, 50, 0)
	add_child(lightning_light)

func _create_rain_audio() -> void:
	audio_rain = AudioStreamPlayer.new()
	audio_rain.name = "RainAudio"
	audio_rain.bus = "Master"
	audio_rain.volume_db = -10.0
	audio_rain.max_polyphony = 1
	
	# Crear sonido de lluvia intensa
	var rain_sound = _generate_rain_sound()
	audio_rain.stream = rain_sound
	
	add_child(audio_rain)

func _create_thunder_audio() -> void:
	audio_thunder = AudioStreamPlayer.new()
	audio_thunder.name = "ThunderAudio"
	audio_thunder.bus = "Master"
	audio_thunder.volume_db = -5.0
	audio_thunder.max_polyphony = 1
	
	# Crear sonido de trueno
	var thunder_sound = _generate_thunder_sound()
	audio_thunder.stream = thunder_sound
	
	add_child(audio_thunder)

func _save_original_lighting() -> void:
	var env = get_world_3d().environment
	if env:
		original_ambient_energy = env.ambient_light_energy
		original_sun_energy = env.directional_light_energy
		original_env_background_color = env.background_color
	else:
		# Valores por defecto si no hay WorldEnvironment
		original_ambient_energy = 0.5
		original_sun_energy = 1.0
		original_env_background_color = Color(0.5, 0.6, 0.8)

func _process(delta: float) -> void:
	if not is_storm_active:
		return
	
	# Sistema de relámpagos
	_update_lightning_system(delta)

# ============================================
# FUNCIONES DE CONTROL DE LA TORMENTA
# ============================================

func activate_storm() -> void:
	if is_storm_active:
		return
	
	is_storm_active = true
	
	print("[StormSystem] Tormenta activada")
	
	# Activar partículas de lluvia
	if rain_particles:
		rain_particles.emitting = true
	
	# Oscurecer ambiente
	_darken_environment(true)
	
	# Iniciar audio de lluvia
	if audio_rain:
		audio_rain.play()
	
	# Primer relámpago inmediato
	next_lightning_time = randf_range(0.5, 1.5)
	
	storm_activated.emit()

func deactivate_storm() -> void:
	if not is_storm_active:
		return
	
	is_storm_active = false
	
	print("[StormSystem] Tormenta desactivada")
	
	# Desactivar partículas
	if rain_particles:
		rain_particles.emitting = false
	
	# Restaurar ambiente
	_darken_environment(false)
	
	# Detener audio
	if audio_rain:
		audio_rain.stop()
	if audio_thunder:
		audio_thunder.stop()
	
	storm_deactivated.emit()

# ============================================
# SISTEMA DE RELÁMPAGOS
# ============================================

func _update_lightning_system(delta: float) -> void:
	if is_lightning_active:
		return
	
	lightning_timer += delta
	
	if lightning_timer >= next_lightning_time:
		_trigger_lightning()

func _trigger_lightning() -> void:
	is_lightning_active = true
	lightning_timer = 0.0
	
	# Destello de luz
	_flash_lightning()
	
	# Reproducir trueno con delay (distancia)
	var thunder_delay = randf_range(0.5, 2.0)
	await get_tree().create_timer(thunder_delay).timeout
	_play_thunder()
	
	# Programar siguiente relámpago
	next_lightning_time = randf_range(lightning_interval_min, lightning_interval_max)
	
	# Terminar destello
	await get_tree().create_timer(lightning_duration).timeout
	_end_lightning()
	
	is_lightning_active = false

func _flash_lightning() -> void:
	if lightning_light:
		# Destello inicial
		lightning_light.light_energy = lightning_intensity
		
		# Posiblemente múltiples destellos
		var flicker_count = randi() % 3 + 1
		for i in range(flicker_count):
			await get_tree().create_timer(0.1).timeout
			lightning_light.light_energy = lightning_intensity * 0.3 if i % 2 == 0 else lightning_intensity
		
		# Oscurecer aún más durante el relámpago
		_darken_environment(true, 0.3)

func _end_lightning() -> void:
	if lightning_light:
		lightning_light.light_energy = 0.0
	
	# Restaurar a estado de tormenta (oscuro pero no totalmente)
	_darken_environment(true, 0.7)

func _play_thunder() -> void:
	if audio_thunder:
		audio_thunder.play()

# ============================================
# MODIFICACIÓN DEL AMBIENTE
# ============================================

func _darken_environment(dark: bool, intensity: float = 1.0) -> void:
	var env = get_world_3d().environment
	if not env:
		return
	
	if dark:
		# Oscurecer ambiente
		env.background_color = Color(0.1, 0.1, 0.15) * intensity
		env.ambient_light_energy = original_ambient_energy * 0.2 * intensity
		env.directional_light_energy = original_sun_energy * 0.1 * intensity
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.glow_enabled = true
		env.glow_intensity = 0.5
		env.glow_strength = 0.8
		env.glow_bloom = 0.1
		env.fog_enabled = true
		env.fog_light_color = Color(0.15, 0.15, 0.2)
		env.fog_density = 0.01
	else:
		# Restaurar ambiente original
		env.background_color = original_env_background_color
		env.ambient_light_energy = original_ambient_energy
		env.directional_light_energy = original_sun_energy
		env.fog_enabled = false

# ============================================
# GENERACIÓN DE SONIDOS
# ============================================

func _generate_rain_sound() -> AudioStreamWAV:
	# Generar sonido de lluvia intensa
	var sample_rate = 44100
	var duration = 5.0
	var samples = int(sample_rate * duration)
	var audio_data = AudioStreamWAV.new()
	
	var data = []
	
	for i in range(samples):
		var t = float(i) / sample_rate
		
		# Ruido rosa para lluvia (más natural que blanco)
		var noise = randf_range(-1.0, 1.0)
		
		# Filtrar graves para lluvia
		var rain_sound = noise * 0.3
		rain_sound += sin(t * 100.0 * PI) * 0.05  # Grave profundo
		
		# Gotas ocasionales más fuertes
		if randf() > 0.998:
			rain_sound += sin(t * 800.0 * PI) * 0.4
		elif randf() > 0.996:
			rain_sound += sin(t * 400.0 * PI) * 0.2
		
		# Envelope suave
		var envelope = 1.0
		if t < 0.5:
			envelope = t / 0.5
		elif t > duration - 0.5:
			envelope = (duration - t) / 0.5
		
		# Loop natural
		var loop_phase = sin(t * 0.5 * PI) * 0.1 + 0.9
		envelope *= loop_phase
		
		var sample = rain_sound * envelope * 0.4
		sample = clamp(sample, -1.0, 1.0)
		var int_sample = int(sample * 32767)
		data.append(int_sample & 0xFF)
		data.append((int_sample >> 8) & 0xFF)
	
	audio_data.data = PackedByteArray(data)
	audio_data.format = AudioStreamWAV.FORMAT_16_BITS
	audio_data.stereo = true
	audio_data.mix_rate = sample_rate
	
	return audio_data

func _generate_thunder_sound() -> AudioStreamWAV:
	# Generar sonido de trueno
	var sample_rate = 22050
	var duration = 4.0
	var samples = int(sample_rate * duration)
	var audio_data = AudioStreamWAV.new()
	
	var data = []
	
	for i in range(samples):
		var t = float(i) / sample_rate
		
		# Inicio abrupto, decaimiento lento
		var envelope = exp(-t * 0.8) if t < 0.5 else exp(-(t - 0.5) * 0.3)
		
		# Ruido de baja frecuencia
		var thunder = randf_range(-1.0, 1.0) * 0.5
		thunder += sin(t * 30.0 * PI) * 0.3
		thunder += sin(t * 50.0 * PI) * 0.2
		
		# Rumbles graves
		thunder += sin(t * 20.0 * PI) * 0.4
		
		# Simular distancia (delay implícito)
		var distance_factor = 1.0
		if t < 0.3:
			distance_factor = t / 0.3
		elif t > 2.0:
			distance_factor = max(0.2, (duration - t) / duration)
		
		var sample = thunder * envelope * distance_factor * 0.6
		sample = clamp(sample, -1.0, 1.0)
		var int_sample = int(sample * 32767)
		data.append(int_sample & 0xFF)
		data.append((int_sample >> 8) & 0xFF)
	
	audio_data.data = PackedByteArray(data)
	audio_data.format = AudioStreamWAV.FORMAT_16_BITS
	audio_data.stereo = true
	audio_data.mix_rate = sample_rate
	
	return audio_data

# ============================================
# GETTERS PARA USO EXTERNO
# ============================================

func is_storm_running() -> bool:
	return is_storm_active

func get_rain_particles() -> GPUParticles3D:
	return rain_particles
