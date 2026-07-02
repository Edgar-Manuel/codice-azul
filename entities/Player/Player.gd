extends CharacterBody3D
## Player - El Cartero Lambda
## No tiene sprite visible, solo cámara y manos

@export var move_speed: float = 5.0
@export var sprint_multiplier: float = 1.7
@export var mouse_sensitivity: float = 0.002

@onready var camera: Camera3D = $Camera3D

var gravity: float = 9.8
var footstep_timer: float = 0.0
var footstep_interval: float = 0.5  # Tiempo entre pasos
var is_walking: bool = false

# Head-bob sutil al caminar (inmersión sin mareo)
const CAMERA_BASE_HEIGHT: float = 1.6
const BOB_AMPLITUDE: float = 0.035
var _bob_time: float = 0.0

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
		# Mirar alrededor es actividad: Protocol47 no debe castigarlo
		PlayerDataManager.last_input_time = Time.get_unix_time_from_system()

	# NOTA: ESC ya no se gestiona aquí — abre el menú de pausa (Main/PauseMenu)

func _physics_process(delta):
	# Gravedad
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Movimiento (acciones propias: WASD + flechas; ui_* solo mapea flechas)
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Sprint con Shift (el tutorial lo prometía pero no estaba implementado)
	var sprinting = Input.is_key_pressed(KEY_SHIFT)
	var current_speed = move_speed * (sprint_multiplier if sprinting else 1.0)

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		is_walking = true
		# Caminar es actividad: antes solo contaban acciones (cruzar puentes,
		# abrir casas) y la amenaza de Protocol47 subía aunque estuvieras jugando
		PlayerDataManager.last_input_time = Time.get_unix_time_from_system()
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)
		is_walking = false

	move_and_slide()

	# Sonidos de pasos y head-bob (más rápidos al correr)
	if is_walking and is_on_floor():
		footstep_timer += delta
		if footstep_timer >= (footstep_interval / (sprint_multiplier if sprinting else 1.0)):
			footstep_timer = 0.0
			_play_footstep()

		_bob_time += delta * current_speed * 1.7
		camera.position.y = CAMERA_BASE_HEIGHT + sin(_bob_time * 2.0) * BOB_AMPLITUDE
		camera.position.x = cos(_bob_time) * BOB_AMPLITUDE * 0.6
	else:
		camera.position.y = lerpf(camera.position.y, CAMERA_BASE_HEIGHT, delta * 5.0)
		camera.position.x = lerpf(camera.position.x, 0.0, delta * 5.0)

	# Actualizar kilómetro actual en PlayerDataManager (nunca negativo)
	PlayerDataManager.current_km = maxi(0, int(position.z / 10.0))

func _play_footstep():
	"""
	Reproduce sonido de paso
	"""
	# Detectar superficie usando raycast
	var surface = _detect_surface()
	
	AudioManager.play_sfx("footstep_" + surface, 0.2, -10.0)  # Pitch variation, volumen bajo

func _detect_surface() -> String:
	"""
	Detecta el tipo de superficie bajo el jugador usando raycast
	Retorna: "wood" si está en puente, "grass" si no
	"""
	# Crear raycast hacia abajo
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		global_position,
		global_position + Vector3(0, -2, 0)
	)
	query.exclude = [self]
	
	var result = space_state.intersect_ray(query)
	
	if result:
		var collider = result.collider
		# Verificar si el collider está en el grupo "bridges"
		if collider and collider.is_in_group("bridges"):
			return "wood"
		# También verificar el padre por si el collider es un StaticBody dentro del puente
		if collider and collider.get_parent() and collider.get_parent().is_in_group("bridges"):
			return "wood"
	
	return "grass"
