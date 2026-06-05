extends Label

var storm_activated: bool = false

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
	elif not GlobalProgress.electricity_activated:
		text = "OBJETIVO:\nActiva la electricidad del mercado"
	elif not storm_activated:
		text = "OBJETIVO:\nRealiza la primera ronda de vigilancia"
	elif GlobalProgress.bodega_lights_off < GlobalProgress.bodegas_total:
		text = "OBJETIVO:\nApaga las luces de las bodegas\n%d/%d" % [GlobalProgress.bodega_lights_off, GlobalProgress.bodegas_total]
	elif GlobalProgress.anomaly_light_reactivated and not GlobalProgress.anomaly_target_reached:
		text = "OBJETIVO:\nInvestiga la luz encendida"
	else:
		text = "OBJETIVO:\nMantén la vigilancia"

func activate_storm_objective() -> void:
	storm_activated = true
