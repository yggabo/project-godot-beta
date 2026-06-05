extends Node3D
class_name BodegaManager

@export var switches: Array[NodePath] = []
@export var lights: Array[NodePath] = []

func _ready() -> void:
	# Conectar cada interruptor para gestionar progreso de luces
	for sw_path in switches:
		var sw = get_node_or_null(sw_path)
		if sw:
			sw.connect("light_turned_off", Callable(self, "_on_light_turned_off"))
	# Inicializar cuenta de luces apagadas
	GlobalProgress.bodega_lights_off = 0

func _on_light_turned_off(bodega_index: int) -> void:
	# Incrementar progreso y actualizar objetivo UI automáticamente
	GlobalProgress.bodega_lights_off += 1
	if GlobalProgress.bodega_lights_off == GlobalProgress.bodegas_total:
		_trigger_anomaly()

func _trigger_anomaly() -> void:
	# Esperar tiempo aleatorio antes de reactivar una luz
	var delay_time: float = randf_range(5.0, 10.0)
	await get_tree().create_timer(delay_time).timeout
	# Reactivar aleatoriamente una de las luces apagadas
	var idx: int = randi() % lights.size()
	var light_node = get_node_or_null(lights[idx])
	if light_node and light_node is Light3D:
		light_node.enabled = true
	# Mostrar diálogo al jugador
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		players[0].show_dialogue("¿No había apagado esa luz?")
	# Registrar anomalía en progreso global
	GlobalProgress.anomaly_light_reactivated = true
	GlobalProgress.anomaly_bodega_index = idx
