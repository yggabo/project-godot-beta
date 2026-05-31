extends CharacterBody3D

@export var speed: float = 5.0
@export var sensivility_mouse: float = 0.002

@onready var camera: Camera3D = $Camera3D
@onready var interact_ray: RayCast3D = $Camera3D/InteractRay
@onready var interact_label: Label = $CanvasLayer/InteractLabel

var pitch: float = 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	interact_label.visible = false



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
	
func _process(delta):

	if interact_ray.is_colliding():

		var collider = interact_ray.get_collider()

		# Buscar padre interactuable
		while collider != null and not collider.has_method("interact"):
			collider = collider.get_parent()

		if collider and collider.has_method("interact"):

			interact_label.visible = true

			if collider.has_method("get_interaction_text"):
				interact_label.text = "[E] " + collider.get_interaction_text()
			else:
				interact_label.text = "[E] "

		else:
			interact_label.visible = false

	else:
		interact_label.visible = false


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
