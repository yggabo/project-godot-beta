class_name StormManager
extends Node3D

## Gestiona el sistema de tormenta que se activa tras arreglar la electricidad
## Controla lluvia, relámpagos, truenos y cambios de ambiente

signal storm_started
signal storm_ended

@export var rain_particles: GPUParticles3D
@export var lightning_light: DirectionalLight3D
@export var world_environment: WorldEnvironment

var is_storm_active: bool = false
var thunder_timer: Timer
var ambient_audio: AudioStreamPlayer
var interior_lights: Array[OmniLight3D] = []

# Colores para el ambiente tormentoso
var normal_ambient_color := Color(0.5, 0.5, 0.5)
var storm_ambient_color := Color(0.15, 0.15, 0.2)
var normal_sky_gradient: Color = Color(0.5, 0.7, 1.0)
var storm_sky_gradient: Color = Color(0.1, 0.1, 0.15)

func _ready() -> void:
	# Crear timer para truenos aleatorios
	thunder_timer = Timer.new()
	thunder_timer.timeout.connect(_on_thunder_timer)
	add_child(thunder_timer)
	
	# Buscar luces del interior del mercado
	_setup_interior_lights()
	
	# Crear reproductor de audio ambiental
	_setup_ambient_audio()

func _setup_interior_lights() -> void:
	# Buscar OmniLight3D en el mercado que serán las luces parciales
	var market_lights_group = get_tree().get_nodes_in_group("market_light")
	for light in market_lights_group:
		if light is OmniLight3D:
			interior_lights.append(light)

func _setup_ambient_audio() -> void:
	ambient_audio = AudioStreamPlayer.new()
	ambient_audio.bus = "Master"
	add_child(ambient_audio)

func start_storm() -> void:
	if is_storm_active:
		return
	
	is_storm_active = true
	GlobalProgress.storm_active = true
	
	# Activar partículas de lluvia
	if rain_particles:
		rain_particles.emitting = true
	
	# Oscurecer el ambiente
	_darken_environment()
	
	# Iniciar secuencia de relámpagos
	_start_lightning_sequence()
	
	# Iniciar audio de tormenta
	_play_storm_audio()
	
	# Iniciar truenos aleatorios
	thunder_timer.start(randf_range(3.0, 6.0))
	
	storm_started.emit()
	
	# ACTIVAR LUCES INTERIORES DEL MERCADO
	activate_interior_lights()

func activate_storm() -> void:
	start_storm()

func stop_storm() -> void:
	if not is_storm_active:
		return
	
	is_storm_active = false
	GlobalProgress.storm_active = false
	
	# Detener partículas
	if rain_particles:
		rain_particles.emitting = false
	
	# Restaurar ambiente
	_restore_environment()
	
	# Detener truenos
	thunder_timer.stop()
	
	# Detener audio
	if ambient_audio:
		ambient_audio.stop()
	
	storm_ended.emit()

func _darken_environment() -> void:
	if world_environment:
		var env = world_environment.environment
		if env:
			# Reducir luz ambiental
			env.ambient_light_color = storm_ambient_color
			env.ambient_light_energy = 0.3
			
			# Oscurecer cielo
			if env.sky and env.sky.sky_material:
				env.sky.sky_material.set_shader_parameter("sky_top", storm_sky_gradient)
				env.sky.sky_material.set_shader_parameter("sky_horizon", storm_sky_gradient.darkened(0.3))
	
	# Oscurecer luz direccional
	if lightning_light:
		lightning_light.light_energy = 0.2
		lightning_light.light_color = Color(0.7, 0.7, 0.8)

func _restore_environment() -> void:
	if world_environment:
		var env = world_environment.environment
		if env:
			env.ambient_light_color = normal_ambient_color
			env.ambient_light_energy = 1.0
	
	if lightning_light:
		lightning_light.light_energy = 1.0
		lightning_light.light_color = Color(1, 1, 0.8)

func _start_lightning_sequence() -> void:
	# Secuencia inicial de relámpagos al activar la tormenta
	_create_lightning_flash()
	await get_tree().create_timer(0.5).timeout
	_play_thunder_sound()
	await get_tree().create_timer(2.0).timeout
	_create_lightning_flash()
	await get_tree().create_timer(0.3).timeout
	_play_thunder_sound()
	await get_tree().create_timer(1.5).timeout
	_create_lightning_flash()
	await get_tree().create_timer(0.8).timeout
	_play_thunder_sound()

func _on_thunder_timer() -> void:
	# Relámpago aleatorio durante la tormenta
	if is_storm_active:
		_create_lightning_flash()
		await get_tree().create_timer(randf_range(0.5, 1.5)).timeout
		_play_thunder_sound()
		
		# Programar siguiente trueno
		thunder_timer.start(randf_range(4.0, 12.0))

func _create_lightning_flash() -> void:
	if not lightning_light:
		return
	
	# Flash brillante
	lightning_light.light_energy = 3.0
	lightning_light.light_color = Color(1, 1, 1)
	
	# Parpadeo rápido
	var flicker_count = randi_range(2, 4)
	for i in range(flicker_count):
		await get_tree().create_timer(0.08).timeout
		lightning_light.light_energy = 0.5 if i % 2 == 0 else 4.0
	
	# Atenuar
	await get_tree().create_timer(0.15).timeout
	lightning_light.light_energy = 0.3

func _play_thunder_sound() -> void:
	var sample_rate = 22050
	var duration = randf_range(2.0, 4.0)
	var samples = int(sample_rate * duration)
	var audio_data = AudioStreamWAV.new()
	
	var data = []
	
	# Generar sonido de trueno (ruido filtrado con decaimiento largo)
	for i in range(samples):
		var t = float(i) / sample_rate
		
		# Ruido con envelope exponencial
		var noise = randf_range(-1.0, 1.0)
		
		# Decaimiento exponencial (el trueno empieza fuerte y decae)
		var decay = exp(-t * 1.5)
		
		# Filtro paso bajo que se cierra gradualmente (simula el retumbar)
		var cutoff = max(0.05, 1.0 - t * 2.0)
		var sample = noise * decay * cutoff * 0.7
		
		# Añadir algunas frecuencias graves para el retumbar
		sample += sin(t * 30.0 * PI) * decay * 0.2
		sample += sin(t * 20.0 * PI) * decay * 0.15
		
		sample = clamp(sample, -1.0, 1.0)
		var int_sample = int(sample * 32767)
		data.append(int_sample & 0xFF)
		data.append((int_sample >> 8) & 0xFF)
	
	audio_data.data = PackedByteArray(data)
	audio_data.format = AudioStreamWAV.FORMAT_16_BITS
	audio_data.stereo = false
	audio_data.mix_rate = sample_rate
	
	if ambient_audio:
		ambient_audio.stream = audio_data
		ambient_audio.play()

func _play_storm_audio() -> void:
	# Crear audio de lluvia/estática constante
	var sample_rate = 22050
	var duration = 10.0  # Bucle de 10 segundos
	var samples = int(sample_rate * duration)
	var audio_data = AudioStreamWAV.new()
	
	var data = []
	
	for i in range(samples):
		var t = float(i) / sample_rate
		
		# Mezcla de ruido blanco (lluvia) con modulaciones
		var noise = randf_range(-1.0, 1.0) * 0.3
		
		# Estática suave
		var static_level = 0.15
		
		# Llovizna base continua
		var rain = sin(t * 500.0 * PI + sin(t * 3.0 * PI) * 10.0) * 0.1
		
		# Goteo ocasional (patrón rítmico)
		var drip_phase = fmod(t, 0.7) / 0.7
		var drip = 0.0
		if drip_phase < 0.1:
			drip = sin(t * 200.0 * PI) * (1.0 - drip_phase * 10.0) * 0.2
		
		var sample = (noise * static_level) + rain + drip
		sample = clamp(sample, -1.0, 1.0)
		
		var int_sample = int(sample * 32767)
		data.append(int_sample & 0xFF)
		data.append((int_sample >> 8) & 0xFF)
	
	audio_data.data = PackedByteArray(data)
	audio_data.format = AudioStreamWAV.FORMAT_16_BITS
	audio_data.stereo = false
	audio_data.mix_rate = sample_rate
	
	if ambient_audio:
		ambient_audio.stream = audio_data
		ambient_audio.play()
		ambient_audio.volume_db = -10.0

## Activa luces tenues y parpadeantes en el interior del mercado
func activate_interior_lights() -> void:
	for light in interior_lights:
		if light:
			light.light_energy = 0.3
			light.light_color = Color(1.0, 0.9, 0.7)  # Tono cálido tenue
			# Iniciar parpadeo
			_create_light_flicker(light)

func _create_light_flicker(light: OmniLight3D) -> void:
	# Patrón de parpadeo irregular
	var flicker_sequence = [0.3, 0.1, 0.25, 0.05, 0.3, 0.15, 0.2, 0.1, 0.3, 0.2]
	var flicker_duration = 0.15
	
	while is_storm_active and light:
		for energy in flicker_sequence:
			if not is_storm_active or not is_instance_valid(light):
				return
			light.light_energy = energy
			await get_tree().create_timer(flicker_duration).timeout
