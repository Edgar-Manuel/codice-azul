extends CharacterBody3D
## Player - El Cartero Lambda
## No tiene sprite visible, solo cámara y manos

@export var move_speed: float = 5.0
@export var mouse_sensitivity: float = 0.002

@onready var camera: Camera3D = $Camera3D

var gravity: float = 9.8
var footstep_timer: float = 0.0
var footstep_interval: float = 0.5  # Tiempo entre pasos
var is_walking: bool = false

func _ready():
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	print("[Player] Cartero Lambda inicializado")

func _input(event):
	# Rotación de cámara con mouse
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, -PI/2, PI/2)

	# Liberar cursor con ESC
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta):
	# Gravedad
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Movimiento
	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if direction:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		is_walking = true
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)
		is_walking = false

	move_and_slide()

	# Sonidos de pasos
	if is_walking and is_on_floor():
		footstep_timer += delta
		if footstep_timer >= footstep_interval:
			footstep_timer = 0.0
			_play_footstep()

	# Actualizar kilómetro actual en PlayerDataManager
	PlayerDataManager.current_km = int(position.z / 10.0)

func _play_footstep():
	"""
	Reproduce sonido de paso
	"""
	# Detectar superficie (por ahora siempre grass)
	var surface = "grass"  # TODO: Detectar si está en puente (wood)

	AudioManager.play_sfx("footstep_" + surface, 0.2, -10.0)  # Pitch variation, volumen bajo
