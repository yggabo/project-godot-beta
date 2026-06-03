class_name MarketInteriorLighting
extends Node3D

## Controla la iluminación interior del mercado tras la activación de la tormenta.
## Las luces se activan con tono tenue y parpadeo.

signal lights_state_changed(is_lit: bool)

# === CONFIGURACIÓN DE LUCES ===
@export var total_lights: int = 6
@export var flickering_lights: int = 3  # Cuántas luces parpadean
@export var flicker_interval_min: float = 0.5
@export var flicker_interval_max: float = 2.0
@export var flicker_duration: float = 0.1
@export var dim_light_energy: float = 0.3  # Energía al 30%
@export var normal_light_energy: float = 1.0
@export var warm_light_color: bool = true

# === REFERENCIAS ===
var light_nodes: Array[OmniLight3D] = []
var flickering_light_indices: Array[int] = []
var flicker_timers: Dictionary = {}
var is_lighting_active: bool = false
var electricity_is_on: bool = false

func _ready() -> void:
	# Buscar luces existentes o crear nuevas
	_find_or_create_lights()
	
	# Configurar parpadeo en algunas luces
	_setup_flickering_lights()

func _find_or_create_lights() -> void:
	# Buscar OmniLight3D existentes en la escena
	var existing_lights = get_tree().get_nodes_in_group("market_lights")
	
	if existing_lights.size() >= total_lights:
		# Usar luces existentes
		for light in existing_lights:
			if light is OmniLight3D:
				light_nodes.append(light)
	else:
		# Crear nuevas luces
		_create_new_lights()

func _create_new_lights() -> void:
	# Crear luces distribuidas en el mercado
	var market_width = 20.0
	var market_length = 30.0
	var height = 4.0
	
	for i in range(total_lights):
		var light = OmniLight3D.new()
		light.name = "MarketLight_" + str(i)
		light.add_to_group("market_lights")
		
		# Posicionar en grid
		var row = i / 3
		var col = i % 3
		var x = -market_width/2 + (col + 1) * market_width/4
		var z = -market_length/2 + (row + 1) * market_length/3
		
		light.position = Vector3(x, height, z)
		
		# Color cálido (como bombillas incandescentes)
		if warm_light_color:
			light.light_color = Color(1.0, 0.9, 0.7)
		else:
			light.light_color = Color.WHITE
		
		light.omni_range = 8.0
		light.omni_attenuation = 0.7
		light.shadow_enabled = true
		light.shadow_bias = 0.5
		
		# Iniciar apagada
		light.light_energy = 0.0
		
		add_child(light)
		light_nodes.append(light)

func _setup_flickering_lights() -> void:
	# Seleccionar índices aleatorios para luces parpadeantes
	flickering_light_indices.clear()
	
	var indices_pool = range(light_nodes.size())
	flickering_light_indices = []
	
	for i in range(mini(flickering_lights, light_nodes.size())):
		var idx = randi() % indices_pool.size()
		flickering_light_indices.append(indices_pool[idx])
		indices_pool.remove_at(idx)
	
	# Inicializar timers de parpadeo
	for idx in flickering_light_indices:
		flicker_timers[idx] = randf_range(flicker_interval_min, flicker_interval_max)

# ============================================
# CONTROL DE ELECTRICIDAD Y LUCES
# ============================================

func set_electricity(on: bool) -> void:
	electricity_is_on = on
	
	if on:
		activate_lighting()
	else:
		deactivate_lighting()

func activate_lighting() -> void:
	if is_lighting_active:
		return
	
	is_lighting_active = true
	
	print("[MarketInteriorLighting] Luces del mercado activadas (tenue)")
	
	for light in light_nodes:
		if light:
			light.light_energy = dim_light_energy
	
	lights_state_changed.emit(true)

func deactivate_lighting() -> void:
	if not is_lighting_active:
		return
	
	is_lighting_active = false
	
	print("[MarketInteriorLighting] Luces del mercado desactivadas")
	
	for light in light_nodes:
		if light:
			light.light_energy = 0.0
	
	lights_state_changed.emit(false)

# ============================================
# SISTEMA DE PARPADEO
# ============================================

func _process(delta: float) -> void:
	if not is_lighting_active:
		return
	
	# Actualizar timers y aplicar parpadeo
	for idx in flickering_light_indices:
		if idx >= light_nodes.size():
			continue
		
		var light = light_nodes[idx]
		if not light:
			continue
		
		flicker_timers[idx] -= delta
		
		if flicker_timers[idx] <= 0:
			# Iniciar parpadeo
			_start_flicker(idx)
			
			# Programar siguiente
			flicker_timers[idx] = randf_range(flicker_interval_min, flicker_interval_max)

func _start_flicker(light_idx: int) -> void:
	if light_idx >= light_nodes.size():
		return
	
	var light = light_nodes[light_idx]
	if not light:
		return
	
	# Parpadeo rápido
	var flicker_count = randi() % 4 + 2
	
	for i in range(flicker_count):
		var tween = create_tween()
		var target_energy = dim_light_energy * 0.2 if i % 2 == 0 else dim_light_energy * 1.5
		tween.tween_property(light, "light_energy", target_energy, flicker_duration)
		await tween.finished
	
	# Restaurar a energía normal
	var restore_tween = create_tween()
	restore_tween.tween_property(light, "light_energy", dim_light_energy, flicker_duration * 2)

# ============================================
# EFECTOS ADICIONALES
# ============================================

func set_emergency_mode(enabled: bool) -> void:
	"""Activa modo de emergencia (luces rojas parpadeantes)"""
	for light in light_nodes:
		if light:
			if enabled:
				light.light_color = Color(1.0, 0.2, 0.1)  # Rojo
			else:
				light.light_color = Color(1.0, 0.9, 0.7) if warm_light_color else Color.WHITE

func set_all_lights_bright(bright: bool) -> void:
	"""Alterna entre luces tenues y brillantes"""
	var target_energy = normal_light_energy if bright else dim_light_energy
	
	for light in light_nodes:
		if light:
			var tween = create_tween()
			tween.tween_property(light, "light_energy", target_energy, 0.5)

# ============================================
# GETTERS
# ============================================

func are_lights_active() -> bool:
	return is_lighting_active

func get_active_light_count() -> int:
	var count = 0
	for light in light_nodes:
		if light and light.light_energy > 0:
			count += 1
	return count
