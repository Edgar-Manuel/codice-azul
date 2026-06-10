extends BaseNPC
## Mara - La Carta Anónima
## Aparece en pausas largas y entrega cartas de otros jugadores

@export var pause_threshold: float = 120.0  # 2 minutos de pausa para aparecer
@export var max_letters_to_give: int = 3

var letter_pool: Array = []  # Cartas de otros jugadores (mock data)
var has_given_letter: bool = false
var spawn_time: float = 0.0

func _ready():
	super._ready()
	npc_id = "mara"
	npc_name = "Mara"
	dialogue_style = "postal"

	spawn_time = Time.get_unix_time_from_system()

	# Cargar pool de cartas mock
	_load_mock_letters()

	print("[Mara] La Carta Anónima inicializada")

func _load_mock_letters():
	"""
	Carga cartas mock de "otros jugadores"
	En producción, esto vendría de un servidor
	"""
	letter_pool = [
		{
			"content": "Crucé 47 puentes hoy. El último se rompió. Me caí al agua. El agua estaba tibia. Como lágrimas viejas.",
			"timestamp": Time.get_unix_time_from_system() - 86400,  # Hace 1 día
			"region": "ES"
		},
		{
			"content": "Mi casa azul favorita está en el km 13. Tiene un sofá mirando al río. Me quedé ahí 3 horas. No sé por qué me fui.",
			"timestamp": Time.get_unix_time_from_system() - 172800,  # Hace 2 días
			"region": "MX"
		},
		{
			"content": "El Protocolo 47 borró a mi primer NPC. Se llamaba... no recuerdo. Eso es lo que duele más.",
			"timestamp": Time.get_unix_time_from_system() - 259200,  # Hace 3 días
			"region": "AR"
		},
		{
			"content": "Hoy no jugué. Solo dejé el juego abierto. El río siguió fluyendo. Yo también, creo.",
			"timestamp": Time.get_unix_time_from_system() - 7200,  # Hace 2 horas
			"region": "CL"
		},
		{
			"content": "¿Alguien más habla con los puentes? Me respondió uno. Dijo que pesaba demasiado. No sé si hablaba de mi cuerpo o mi alma.",
			"timestamp": Time.get_unix_time_from_system() - 43200,  # Hace 12 horas
			"region": "US"
		}
	]

	print("[Mara] Pool de cartas cargado: %d cartas disponibles" % letter_pool.size())

func generate_dialogue() -> String:
	"""
	Mara ofrece cartas de otros jugadores
	"""
	if has_given_letter:
		return "Ya te di lo que tenía. Volveré cuando haya más cartas para ti."

	var letters_available = min(letter_pool.size(), max_letters_to_give)

	if letters_available > 0:
		return """Llevo cartas de otros carteros.

No sé quiénes son. No sé de dónde vienen.
Pero escribieron para alguien. Quizá para ti.

¿Quieres leerlas? (Presiona E para recibir)"""
	else:
		return "No tengo cartas nuevas ahora. El río está silencioso."

func on_player_proximity():
	"""
	Cuando el jugador se acerca, ofrecer cartas.
	Mara solo habla si el jugador viene de una pausa larga; el filtro
	debe aplicarse ANTES de iniciar el diálogo.
	"""
	if PlayerDataManager.get_idle_time() < pause_threshold:
		return

	super.on_player_proximity()

func give_letter_to_player() -> Dictionary:
	"""
	Da una carta de otro jugador al jugador
	"""
	if letter_pool.is_empty() or has_given_letter:
		return {}

	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var selected = letter_pool[rng.randi() % letter_pool.size()]

	# Crear carta importada
	var letter_system = get_node_or_null("/root/Main/LetterSystem")
	if not letter_system:
		return {}

	var imported_letter = letter_system.import_letter_from_other_player(selected)

	has_given_letter = true

	print("[Mara] Carta entregada al jugador: %s" % imported_letter.get("id", "unknown"))

	# Generar carta en el sistema para que aparezca en la UI
	var letter_ui = get_tree().get_first_node_in_group("letter_ui")
	if letter_ui and letter_ui.has_method("force_show_letter"):
		letter_ui.force_show_letter(imported_letter)

	return imported_letter

func on_letter_delivered_by_player(letter: Dictionary):
	"""
	El jugador envía una respuesta que se añade al pool
	"""
	if not letter.has("is_response") or not letter["is_response"]:
		return

	_upload_letter(letter)

func _upload_letter(letter: Dictionary):
	"""
	Sube una carta al pool (mock - en producción iría a servidor)
	"""
	var data = {
		"content": letter.get("content", ""),
		"timestamp": Time.get_unix_time_from_system(),
		"region": OS.get_locale()
	}

	# En producción: HTTP POST a servidor
	# Por ahora: añadir al pool local
	letter_pool.append(data)

	print("[Mara] Carta añadida al pool local (mock): %s..." % data["content"].left(50))

func _input(event):
	"""
	Detectar tecla E para recibir carta
	"""
	if not _dialogue_active:
		return

	# Verificar que el jugador esté cerca
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		return

	var distance = global_position.distance_to(player.global_position)
	if distance > 5.0:
		return

	# E para recibir carta (acción remapeable)
	if event.is_action_pressed("interact"):
		give_letter_to_player()

# Función estática para spawning dinámico
static func should_spawn_mara(player_idle_time: float, current_km: int) -> bool:
	"""
	Determina si Mara debería aparecer
	"""
	# Aparecer cada 100 km si el jugador está en pausa larga
	if player_idle_time > 120.0 and current_km % 100 == 0:
		return true
	return false
