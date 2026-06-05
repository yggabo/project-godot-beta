extends Area3D
class_name AnomalyTrigger

@export var bodega_index: int

func _ready() -> void:
    body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
    if not body.is_in_group("player"):
        return
    if GlobalProgress.anomaly_light_reactivated and GlobalProgress.anomaly_bodega_index == bodega_index:
        body.finish_beta()
        GlobalProgress.anomaly_target_reached = true
