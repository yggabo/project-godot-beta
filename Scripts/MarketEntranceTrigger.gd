extends Area3D

var triggered: bool = false
var ambient_audio: AudioStreamPlayer
var storm_audio: AudioStreamPlayer
var inside_storm_audio: AudioStreamPlayer

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_setup_audio()

func _setup_audio() -> void:
	# Audio para ambiente normal
	ambient_audio = AudioStreamPlayer.new()
	ambient_audio.bus = "Master"
	add_child(ambient_audio)
	# Crear audio de lluvia suave para interior
	_create_interior_rain_audio()

func _create_interior_rain_audio() -> void:
	var sample_rate = 22050
	var duration = 8.0
	var samples = int(sample_rate * duration)
	var audio_data = AudioStreamWAV.new()
	
	var data = []
	for i in range(samples):
		var t = float(i) / sample_rate
		# Lluvia suave con ecos (reverberación simulada)
		var rain = sin(t * 300.0 * PI + sin(t * 2.0 * PI) * 5.0) * 0.08
		var echo1 = sin(t * 300.0 * PI + 1.5) * 0.04
		var echo2 = sin(t * 300.0 * PI + 3.0) * 0.02
		# Estática suave
		var noise = randf_range(-1.0, 1.0) * 0.05
		var sample = rain + echo1 + echo2 + noise
		sample = clamp(sample, -1.0, 1.0)
		var int_sample = int(sample * 32767)
		data.append(int_sample & 0xFF)
		data.append((int_sample >> 8) & 0xFF)
	
	audio_data.data = PackedByteArray(data)
	audio_data.format = AudioStreamWAV.FORMAT_16_BITS
	audio_data.stereo = false
	audio_data.mix_rate = sample_rate
	inside_storm_audio = AudioStreamPlayer.new()
	inside_storm_audio.stream = audio_data
	inside_storm_audio.bus = "Master"
	add_child(inside_storm_audio)

func _on_body_entered(body: Node) -> void:
	if triggered: return
	if body.is_in_group("player") and Gate.gate_opened:
		triggered = true
		body.show_dialogue("He llegado al mercado...")
		GlobalProgress.entered_market = true
		GlobalProgress.is_inside_market = true
		# Si hay tormenta activa, reproducir audio de lluvia en interior
		if GlobalProgress.storm_active:
			_play_storm_interior_audio()
			# Activar luces tenues del mercado
			_activate_market_lights()

func _play_storm_interior_audio() -> void:
	if ambient_audio:
		ambient_audio.stop()
	if inside_storm_audio:
		inside_storm_audio.play()

func _activate_market_lights() -> void:
	var storm_manager = get_tree().get_first_node_in_group("storm_manager")
	if storm_manager and storm_manager.has_method("activate_interior_lights"):
		storm_manager.activate_interior_lights()
