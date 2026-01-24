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

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var area: Area3D = $Area3D
@onready var collision_shape: CollisionShape3D = $Area3D/CollisionShape3D

func _ready():
	add_to_group("houses")
	_setup_visuals()
	_connect_signals()

	print("[BlueHouse] Casa %s creada en km %d" % [house_id, kilometer])

func _setup_visuals():
	"""
	Configura la apariencia visual de la casa
	"""
	# Crear mesh de casa (cubo simple por ahora)
	if mesh_instance:
		# Casas doradas usan shader especial
		if is_golden_flag:
			var golden_material = load("res://materials/golden_house_material.tres")
			if golden_material:
				mesh_instance.material_override = golden_material.duplicate()
			else:
				# Fallback si no se encuentra el material
				var material = StandardMaterial3D.new()
				material.albedo_color = Color(1.0, 0.84, 0.0)
				material.emission_enabled = true
				material.emission = Color(1.0, 0.9, 0.5)
				material.emission_energy = 0.8
				material.metallic = 0.4
				mesh_instance.material_override = material
		else:
			# Casas normales o impresas
			var material = StandardMaterial3D.new()

			if is_printed_flag:
				material.albedo_color = house_color.lightened(0.3)  # Más brillante
				material.emission_enabled = true
				material.emission = house_color.lightened(0.5)
				material.emission_energy = 0.2  # Ligera emisión
			else:
				material.albedo_color = house_color

			material.metallic = 0.2
			material.roughness = 0.7

			mesh_instance.material_override = material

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
	kilometer = data.get("position", Vector3.ZERO).z / 10.0  # Conversión
	discovery_time = Time.get_unix_time_from_system()  # Timestamp actual

	# Verificar si es una casa exportada/importada
	if ExportManager.is_house_exported(house_id):
		is_golden_flag = true
		is_printed_flag = true

	# Posicionar en el mundo
	position = data.get("position", Vector3.ZERO)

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
