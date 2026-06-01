class_name EquipmentItem
extends Area3D

@export var item_name: String = "objeto"
var collected: bool = false

func interact() -> void:
	if collected: return
	collected = true
	GlobalProgress.equipment_collected += 1
	var player = get_tree().get_first_node_in_group("player")
	if player:
		if GlobalProgress.equipment_collected < 3:
			player.show_dialogue(str(GlobalProgress.equipment_collected) + "/3 objetos recogidos")
		else:
			player.show_dialogue("3/3 objetos recogidos\nSupervisor: Bien. Ahora ve a la caja eléctrica y restablece la energía.")
	hide()
	queue_free()

func get_interaction_text() -> String:
	return "Recoger " + item_name
