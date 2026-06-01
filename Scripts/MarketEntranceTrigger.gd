extends Area3D

var triggered: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if triggered: return
	if body.is_in_group("player") and Gate.gate_opened:
		triggered = true
		body.show_dialogue("He llegado al mercado...")
		GlobalProgress.entered_market = true
