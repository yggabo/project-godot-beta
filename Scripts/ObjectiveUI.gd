extends Label

func _process(_delta: float) -> void:
	if not Key.has_key:
		text = "OBJETIVO:\nEncontrar la llave"
	elif not Gate.gate_opened:
		text = "OBJETIVO:\nAbrir el portón"
	elif not GlobalProgress.entered_market:
		text = "OBJETIVO:\nEntrar al mercado"
	elif not GlobalProgress.entered_booth:
		text = "OBJETIVO:\nDirígete a la caseta del vigilante"
	elif GlobalProgress.equipment_collected < 3:
		text = "OBJETIVO:\nRecoge tu equipo de trabajo"
	else:
		text = "OBJETIVO:\nActiva la electricidad del mercado"
