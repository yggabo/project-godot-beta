class_name StormSystem
extends Node3D

@onready var rain_particles: GPUParticles3D = $RainParticles
@onready var lightning_light: DirectionalLight3D = $LightningLight
@onready var audio_thunder: AudioStreamPlayer3D = $AudioThunder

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
