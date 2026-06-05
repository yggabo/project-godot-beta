extends CharacterBody3D

@export var speed: float = 5.0
@export var sensivility_mouse: float = 0.002

@onready var camera: Camera3D = $Camera3D
@onready var interact_ray: RayCast3D = $Camera3D/InteractRay
@onready var player_ui: PlayerUI = $CanvasLayer
@onready var dialogue_label: Label = $CanvasLayer/DialogueLabel
@onready var black_fade: ColorRect = $CanvasLayer/BlackFade
@onready var final_label: Label = $CanvasLayer/BlackFade/FinalLabel

var pitch: float = 0.0
var dialogue_timer: SceneTreeTimer

func _ready() -> void:
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player_ui.set_interaction_text("")
	dialogue_label.visible = false
	black_fade.visible = false

func show_dialogue(text_to_show: String) -> void:
	dialogue_label.text = text_to_show
	dialogue_label.visible = true
	
	if dialogue_timer:
		dialogue_timer.timeout.disconnect(_on_dialogue_timeout)
	
	dialogue_timer = get_tree().create_timer(3.0)
	dialogue_timer.timeout.connect(_on_dialogue_timeout)

func _on_dialogue_timeout() -> void:
	dialogue_label.visible = false

func finish_beta() -> void:
	black_fade.visible = true
	var tween = create_tween()
	tween.tween_property(black_fade, "color", Color(0, 0, 0, 1), 2.0)
	tween.tween_property(final_label, "modulate:a", 1.0, 1.0)
	tween.finished.connect(func(): Input.mouse_mode = Input.MOUSE_MODE_VISIBLE)



func _input(event):
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * sensivility_mouse)

		pitch = clamp(pitch - event.relative.y * sensivility_mouse,
			deg_to_rad(-89),
			deg_to_rad(89))

		camera.rotation.x = pitch

	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

		#INTERACCIÓN CON E
		if event.is_action_pressed("interaccion"):
			try_interact()


func _physics_process(delta: float) -> void:
	var direction = Vector3.ZERO

	if Input.is_action_pressed("mover_adelante"):
		direction -= transform.basis.z
	if Input.is_action_pressed("mover_atras"):
		direction += transform.basis.z
	if Input.is_action_pressed("izq"):
		direction -= transform.basis.x
	if Input.is_action_pressed("der"):
		direction += transform.basis.x

	direction = direction.normalized()

	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	if not is_on_floor():
		velocity.y -= 9.8 * delta

	move_and_slide()
	
func _process(_delta: float) -> void:

	if interact_ray.is_colliding():

		var collider = interact_ray.get_collider()

		# Buscar padre interactuable
		while collider != null and not collider.has_method("interact"):
			collider = collider.get_parent()

		if collider and collider.has_method("interact"):

			var interaction_text: String = "[E] "

			if collider.has_method("get_interaction_text"):
				interaction_text += collider.get_interaction_text()

			player_ui.set_interaction_text(interaction_text)

		else:
			player_ui.set_interaction_text("")

	else:
		player_ui.set_interaction_text("")


#FUNCIÓN DE INTERACCIÓN
func try_interact():
	if not interact_ray.is_colliding():
		return

	var collider = interact_ray.get_collider()

	# Subir por el árbol hasta encontrar algo interactuable
	while collider != null and not collider.has_method("interact"):
		collider = collider.get_parent()

	if collider and collider.has_method("interact"):
		collider.interact()
