extends Node3D
## Bridge - Puente sobre el río
## Algunos puentes hablan (Silas)

signal bridge_crossed(bridge_id: String)
signal bridge_weight_exceeded(bridge_id: String)
signal player_on_bridge(bridge_id: String)

@export var bridge_id: String = ""
@export var material_type: String = "wood"  # wood, stone, rope, memory
@export var state: String = "stable"  # stable, ruin, collapsed
@export var bridge_name: String = ""
@export var weight_limit: float = 100.0
@export var kilometer: int = 0
@export var has_dialogue: bool = false

var is_crossed: bool = false
var is_player_on_bridge: bool = false
var current_weight: float = 0.0

@onready var visual_root: Node3D = $Visual
@onready var mesh_instance: MeshInstance3D = $Visual/MeshInstance3D
@onready var area: Area3D = $Area3D
@onready var collision_shape: CollisionShape3D = $Area3D/CollisionShape3D
@onready var static_body: StaticBody3D = $StaticBody3D

func _ready():
	add_to_group("bridges")
	# También añadir StaticBody al grupo para detección de raycast del jugador
	if static_body:
		static_body.add_to_group("bridges")
	_setup_visuals()
	_connect_signals()

	print("[Bridge] Puente %s creado en km %d" % [bridge_id, kilometer])

func _setup_visuals():
	"""
	Configura la apariencia visual del puente: tablero arqueado, rampas,
	barandillas y postes. El material del tablero depende del tipo; los
	puentes "memory" son etéreos y emisivos.
	"""
	if not visual_root:
		return

	var deck_mat = StandardMaterial3D.new()
	var detail_mat = StandardMaterial3D.new()  # postes y barandillas

	match material_type:
		"wood":
			deck_mat.albedo_color = Color(0.42, 0.28, 0.16)
			deck_mat.roughness = 0.9
			detail_mat.albedo_color = Color(0.32, 0.21, 0.12)
			detail_mat.roughness = 0.92
		"stone":
			deck_mat.albedo_color = Color(0.52, 0.52, 0.56)
			deck_mat.roughness = 0.95
			detail_mat.albedo_color = Color(0.42, 0.42, 0.46)
			detail_mat.roughness = 0.95
		"rope":
			deck_mat.albedo_color = Color(0.58, 0.47, 0.30)
			deck_mat.roughness = 0.98
			detail_mat.albedo_color = Color(0.48, 0.38, 0.24)
			detail_mat.roughness = 0.98
		"memory":
			deck_mat.albedo_color = Color(0.75, 0.80, 1.0, 0.85)
			deck_mat.emission_enabled = true
			deck_mat.emission = Color(0.45, 0.55, 1.0)
			deck_mat.emission_energy_multiplier = 1.2
			deck_mat.roughness = 0.2
			detail_mat.albedo_color = Color(0.75, 0.80, 1.0, 0.7)
			detail_mat.emission_enabled = true
			detail_mat.emission = Color(0.45, 0.55, 1.0)
			detail_mat.emission_energy_multiplier = 1.6
			detail_mat.roughness = 0.2

	# Estado afecta opacidad (ruina/colapsado se desvanecen)
	var alpha = 1.0
	match state:
		"ruin":
			alpha = 0.7
		"collapsed":
			alpha = 0.3
	if alpha < 1.0 or material_type == "memory":
		deck_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		detail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		deck_mat.albedo_color.a = minf(deck_mat.albedo_color.a, alpha)
		detail_mat.albedo_color.a = minf(detail_mat.albedo_color.a, alpha)

	for child in visual_root.get_children():
		if child is MeshInstance3D:
			var is_deck = child.name in ["MeshInstance3D", "RampL", "RampR"]
			child.material_override = deck_mat if is_deck else detail_mat

func _connect_signals():
	"""
	Conecta señales del Area3D
	"""
	if area:
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)

func initialize(data: Dictionary):
	"""
	Inicializa el puente con datos del RiverGenerator
	"""
	bridge_id = data.get("id", "bridge_unknown")
	material_type = data.get("material", "wood")
	state = data.get("state", "stable")
	bridge_name = data.get("name", "Puente Sin Nombre")
	weight_limit = data.get("weight_limit", 100.0)
	is_crossed = data.get("crossed", false)
	kilometer = int(data.get("position", Vector3.ZERO).z / 10.0)
	has_dialogue = data.get("has_dialogue", false)

	# Posicionar en el mundo
	position = data.get("position", Vector3.ZERO)

	_setup_visuals()

func cross_bridge(player_weight: float = 10.0):
	"""
	El jugador cruza el puente
	"""
	if is_crossed:
		return

	current_weight = player_weight

	# Verificar límite de peso
	if current_weight > weight_limit:
		print("[Bridge] ¡Peso excedido! Puente %s se colapsa" % bridge_id)
		state = "collapsed"
		_setup_visuals()
		emit_signal("bridge_weight_exceeded", bridge_id)
		return

	is_crossed = true
	print("[Bridge] Puente %s cruzado" % bridge_id)

	# Sonido de cruzar puente
	AudioManager.play_sfx("bridge_cross")

	emit_signal("bridge_crossed", bridge_id)

	# Generar carta sobre cruzar el puente
	var letter_system = get_node_or_null("/root/Main/LetterSystem")
	if letter_system and letter_system.has_method("register_action"):
		letter_system.register_action({
			"type": "cross_bridge",
			"kilometer": kilometer,
			"bridge_weight": weight_limit,
			"my_weight": player_weight,
			"timestamp": Time.get_unix_time_from_system()
		})

	# Registrar acción en PlayerDataManager
	PlayerDataManager.register_action("cross_bridge", {"bridge_id": bridge_id})
	PlayerDataManager.increment_stat("bridges_crossed", 1)

	# Si tiene diálogo (Silas), mostrar
	if has_dialogue:
		_speak_silas()

func _speak_silas():
	"""
	Silas (el puente vivo) habla
	"""
	var emotional_weight = PlayerDataManager.playtime_seconds / 60.0  # minutos jugados
	var willpower = 1.0 - PlayerDataManager.protocol47_affinity

	var dialogue = "Peso emotivo: %.1f kg. Resistencia: %.2f. ¿Seguro que quieres cruzarme?" % [
		emotional_weight,
		willpower
	]

	print("[Silas] %s" % dialogue)

	# Mostrar en el UI de diálogo (subtítulos)
	get_tree().call_group("dialogue_ui", "show_dialogue", "Silas, el Puente", dialogue)

func _on_body_entered(body):
	"""
	Detecta cuando el jugador entra al puente
	"""
	if body.is_in_group("player"):
		is_player_on_bridge = true
		emit_signal("player_on_bridge", bridge_id)
		print("[Bridge] Jugador sobre puente %s" % bridge_id)

		# Cruzar automáticamente
		cross_bridge()

func _on_body_exited(body):
	"""
	Detecta cuando el jugador sale del puente
	"""
	if body.is_in_group("player"):
		is_player_on_bridge = false
		current_weight = 0.0

func get_bridge_id() -> String:
	"""
	Retorna el ID del puente
	"""
	return bridge_id
