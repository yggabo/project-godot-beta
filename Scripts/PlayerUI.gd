extends CanvasLayer
class_name PlayerUI

@onready var interact_label: Label = $InteractLabel
var override_text: String = ""

func _ready() -> void:
	add_to_group("ui")
	interact_label.visible = false

func set_interaction_text(text: String) -> void:
	if override_text != "":
		return
	_apply_text(text)

func show_interaction_text_override(text: String) -> void:
	override_text = text
	_apply_text(text)

func clear_interaction_text_override() -> void:
	if override_text == "":
		return
	override_text = ""
	_apply_text("")

func _apply_text(text: String) -> void:
	var should_show: bool = text != ""
	interact_label.visible = should_show
	interact_label.text = text
