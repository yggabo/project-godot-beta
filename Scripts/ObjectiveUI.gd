extends Label

func _process(_delta: float) -> void:
	if not Key.has_key:
		text = "OBJETIVO:\nEncontrar la llave."
	elif not Gate.gate_opened:
		text = "OBJETIVO:\nAbrir el portón."
	else:
		text = "OBJETIVO COMPLETO"
