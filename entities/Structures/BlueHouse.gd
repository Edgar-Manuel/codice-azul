extends Node3D
## BlueHouse - Casa Azul a lo largo del río
## Puede ser abierta, imprimida (inmune), o borrada por Protocol47

signal house_opened(house_id: String)
signal house_printed(house_id: String)
signal player_entered(house_id: String)
signal player_exited(house_id: String)

@export var house_id: String = ""
@export var house_color: Color = Color(0.3, 0.5, 0.9)
@export var is_open: bool = false
@export var is_printed_flag: bool = false
@export var is_golden_flag: bool = false
@export var house_content: String = ""
@export var importance: float = 0.5
@export var kilometer: int = 0
@export var discovery_time: int = 0  # Timestamp de descubrimiento

var _player_inside: bool = false
var _age: int = 0  # Días de sesión desde creación

@onready var visual_root: Node3D = $Visual
@onready var mesh_instance: MeshInstance3D = $Visual/MeshInstance3D
@onready var roof: MeshInstance3D = $Visual/Roof
@onready var door: MeshInstance3D = $Visual/Door
@onready var chimney: MeshInstance3D = $Visual/Chimney
@onready var window_light: OmniLight3D = $Visual/WindowLight
@onready var area: Area3D = $Area3D
@onready var collision_shape: CollisionShape3D = $Area3D/CollisionShape3D

const WINDOW_NODES = ["Visual/WindowL", "Visual/WindowR", "Visual/WindowSide"]

func _ready():
	add_to_group("houses")
	_setup_visuals()
	_connect_signals()

	print("[BlueHouse] Casa %s creada en km %d" % [house_id, kilometer])

func _setup_visuals():
	"""
	Configura la apariencia visual de la casa: muros tintados con el azul
	procedural, tejado a dos aguas, puerta de madera, ventanas emisivas
	cálidas y luz interior en casas importantes o preservadas.
	"""
	if not mesh_instance:
		return

	if is_golden_flag:
		# Casas reimportadas: doradas y luminosas
		var golden_material = load("res://materials/golden_house_material.tres")
		var walls_mat: Material
		if golden_material:
			walls_mat = golden_material.duplicate()
		else:
			var m = StandardMaterial3D.new()
			m.albedo_color = Color(1.0, 0.84, 0.0)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.9, 0.5)
			m.emission_energy_multiplier = 0.8
			m.metallic = 0.4
			walls_mat = m
		mesh_instance.material_override = walls_mat
		if roof:
			roof.material_override = walls_mat
	else:
		var walls = StandardMaterial3D.new()
		walls.albedo_color = house_color
		walls.roughness = 0.85
		if is_printed_flag:
			# Preservada: el azul respira luz propia
			walls.albedo_color = house_color.lightened(0.2)
			walls.emission_enabled = true
			walls.emission = house_color.lightened(0.4)
			walls.emission_energy_multiplier = 0.25
		mesh_instance.material_override = walls

		if roof:
			var roof_mat = StandardMaterial3D.new()
			roof_mat.albedo_color = house_color.darkened(0.55)
			roof_mat.roughness = 0.7
			roof.material_override = roof_mat

	if door:
		var door_mat = StandardMaterial3D.new()
		door_mat.albedo_color = Color(0.32, 0.21, 0.12)
		door_mat.roughness = 0.9
		door.material_override = door_mat

	if chimney:
		var chimney_mat = StandardMaterial3D.new()
		chimney_mat.albedo_color = Color(0.38, 0.36, 0.40)
		chimney_mat.roughness = 0.95
		chimney.material_override = chimney_mat

	# Ventanas: luz cálida habitada (dorada en casas golden)
	var window_mat = StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.9, 0.75, 0.45)
	window_mat.emission_enabled = true
	window_mat.emission = Color(1.0, 0.85, 0.55) if is_golden_flag else Color(1.0, 0.78, 0.45)
	window_mat.emission_energy_multiplier = 2.2
	for path in WINDOW_NODES:
		var w = get_node_or_null(path)
		if w:
			w.material_override = window_mat

	# Luz real solo en casas relevantes (rendimiento: emisión + glow para el resto)
	if window_light:
		var lit = importance > 0.6 or is_printed_flag or is_golden_flag
		window_light.light_energy = 1.4 if lit else 0.0
		if is_golden_flag:
			window_light.light_color = Color(1.0, 0.88, 0.5)

func _connect_signals():
	"""
	Conecta señales del Area3D
	"""
	if area:
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)

func initialize(data: Dictionary):
	"""
	Inicializa la casa con datos del RiverGenerator
	"""
	house_id = data.get("id", "house_unknown")
	house_color = data.get("color", Color(0.3, 0.5, 0.9))
	is_open = data.get("is_open", false)
	is_printed_flag = data.get("is_printed", false)
	is_golden_flag = data.get("is_golden", false)
	house_content = data.get("contains", "Vacío")
	importance = data.get("importance", 0.5)
	kilometer = int(data.get("position", Vector3.ZERO).z / 10.0)  # Conversión
	discovery_time = int(Time.get_unix_time_from_system())  # Timestamp actual

	# Verificar si es una casa exportada/importada
	if ExportManager.is_house_exported(house_id):
		is_golden_flag = true
		is_printed_flag = true

	# Posicionar en el mundo, con la puerta mirando al río
	position = data.get("position", Vector3.ZERO)
	# La puerta está en +Z local: rotación de -90° la orienta hacia -X (río)
	if position.x > 0.0:
		rotation.y = -PI * 0.5
	else:
		rotation.y = PI * 0.5
	rotation.y += fmod(float(house_id.hash() % 100), 100.0) / 100.0 * 0.3 - 0.15

	_setup_visuals()

func open_house():
	"""
	Abre la casa y revela su contenido
	"""
	if is_open:
		return

	is_open = true
	print("[BlueHouse] Casa %s abierta. Contenido: %s" % [house_id, house_content])

	# Sonido de puerta abriéndose
	AudioManager.play_sfx("door_open")

	# Visual feedback: pulse animation
	_play_discovery_animation()

	emit_signal("house_opened", house_id)

	# Generar carta sobre abrir la puerta
	var letter_system = get_node_or_null("/root/Main/LetterSystem")
	if letter_system and letter_system.has_method("register_action"):
		letter_system.register_action({
			"type": "open_door",
			"kilometer": kilometer,
			"house_content": house_content,
			"timestamp": Time.get_unix_time_from_system()
		})

	# Registrar acción en PlayerDataManager
	PlayerDataManager.register_action("open_house", {"house_id": house_id})
	PlayerDataManager.increment_stat("houses_visited", 1)

func print_house():
	"""
	Marca la casa como imprimida (inmune al Protocol47)
	"""
	if is_printed_flag:
		return

	is_printed_flag = true
	print("[BlueHouse] Casa %s imprimida y marcada como inmune" % house_id)

	emit_signal("house_printed", house_id)

	# Notificar al Protocol47
	Protocol47.on_entity_printed(house_id)

	# Cambiar apariencia visual
	_setup_visuals()

func make_golden():
	"""
	Convierte la casa en dorada (reimportada desde QR)
	"""
	is_golden_flag = true
	is_printed_flag = true  # También es inmune
	_setup_visuals()

func set_golden_flag(value: bool):
	"""
	Establece el flag de golden (usado por ExportManager)
	"""
	is_golden_flag = value
	is_printed_flag = value  # Golden houses son inmunes
	_setup_visuals()
	print("[BlueHouse] Casa %s marcada como golden: %s" % [house_id, value])

func is_printed() -> bool:
	"""
	Retorna si la casa está impresa
	"""
	return is_printed_flag

func get_house_id() -> String:
	"""
	Retorna el ID de la casa
	"""
	return house_id

func get_age() -> int:
	"""
	Retorna edad en días de sesión
	"""
	return _age

func increment_age():
	"""
	Incrementa la edad de la casa (llamado al inicio de cada sesión)
	"""
	_age += 1

func _play_discovery_animation():
	"""
	Reproduce una animación de descubrimiento con efecto de pulse
	"""
	if not visual_root:
		return

	# Guardar escala original
	var original_scale = visual_root.scale

	# Crear tween para pulse animation (sobre todo el conjunto visual)
	var tween = create_tween().set_parallel(false)
	tween.tween_property(visual_root, "scale", original_scale * 1.1, 0.15).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual_root, "scale", original_scale * 0.96, 0.1).set_ease(Tween.EASE_IN)
	tween.tween_property(visual_root, "scale", original_scale, 0.1).set_ease(Tween.EASE_OUT)

	# Spawn particle effect simple
	_spawn_discovery_particles()

func _spawn_discovery_particles():
	"""
	Crea partículas simples para celebrar el descubrimiento
	"""
	# Crear GPUParticles3D simple
	var particles = GPUParticles3D.new()
	particles.emitting = true
	particles.one_shot = true
	particles.amount = 20
	particles.lifetime = 0.8
	particles.explosiveness = 0.8

	# Material de partículas (esferas azules pequeñas)
	var particle_material = StandardMaterial3D.new()
	if is_golden_flag:
		particle_material.albedo_color = Color(1, 0.9, 0.5)  # Dorado
		particle_material.emission_enabled = true
		particle_material.emission = Color(1, 0.9, 0.5)
		particle_material.emission_energy_multiplier = 2.0
	else:
		particle_material.albedo_color = house_color
		particle_material.emission_enabled = true
		particle_material.emission = house_color
		particle_material.emission_energy_multiplier = 1.5

	particle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Mesh de partícula (esfera pequeña)
	var sphere_mesh = SphereMesh.new()
	sphere_mesh.radial_segments = 8
	sphere_mesh.rings = 4
	sphere_mesh.radius = 0.1
	sphere_mesh.height = 0.2
	sphere_mesh.material = particle_material

	# Process material para movimiento
	var process_mat = ParticleProcessMaterial.new()
	process_mat.direction = Vector3(0, 1, 0)
	process_mat.spread = 180.0
	process_mat.initial_velocity_min = 1.0
	process_mat.initial_velocity_max = 3.0
	process_mat.gravity = Vector3(0, -9.8, 0)
	process_mat.scale_min = 0.5
	process_mat.scale_max = 1.5

	particles.process_material = process_mat
	particles.draw_pass_1 = sphere_mesh

	# Posicionar en el centro de la casa
	particles.position = Vector3(0, 2, 0)

	add_child(particles)

	# Autodestruir después de 2 segundos (sin await: si la casa se libera
	# durante la espera, el await quedaba colgado de un objeto muerto)
	get_tree().create_timer(2.0).timeout.connect(particles.queue_free)

func _on_body_entered(body):
	"""
	Detecta cuando el jugador entra al área
	"""
	if body.is_in_group("player"):
		_player_inside = true
		emit_signal("player_entered", house_id)
		print("[BlueHouse] Jugador entró a casa %s" % house_id)

		# Abrir automáticamente (o mostrar prompt)
		open_house()

func _on_body_exited(body):
	"""
	Detecta cuando el jugador sale del área
	"""
	if body.is_in_group("player"):
		_player_inside = false
		emit_signal("player_exited", house_id)
		print("[BlueHouse] Jugador salió de casa %s" % house_id)

func get_export_data() -> Dictionary:
	"""
	Exporta datos de la casa para PDF/QR
	"""
	return {
		"id": house_id,
		"color": {
			"r": house_color.r,
			"g": house_color.g,
			"b": house_color.b
		},
		"position": {
			"x": position.x,
			"y": position.y,
			"z": position.z
		},
		"content": house_content,
		"kilometer": kilometer,
		"importance": importance,
		"discovery_time": discovery_time,
		"export_timestamp": Time.get_unix_time_from_system()
	}
