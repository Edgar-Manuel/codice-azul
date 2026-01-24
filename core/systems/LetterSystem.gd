extends Node
## LetterSystem - Sistema de Generación de Cartas Poéticas
## Genera cartas basadas en acciones del jugador
## CRÍTICO: Las cartas viven solo en RAM, a menos que se exporten

signal letter_created(letter: Dictionary)
signal letter_delivered(letter_id: String, recipient: String)

class_name LetterSystem

# Cache volátil de cartas (se pierde al cerrar)
var _volatile_cache: Array = []
const MAX_CACHE_SIZE: int = 100

# Plantillas de contenido poético
const LETTER_TEMPLATES = {
	"cross_bridge": [
		"Hoy crucé el puente {km} y pensé en ti. ¿Lo cruzaste tú también? Te dejé la mitad del puente por si necesitas volver.",
		"Puente {km}. Madera vieja. Cada tabla cruje diferente. La tercera suena como tu nombre.",
		"En el km {km} hay un puente que no sabía que estaba buscando. Ahora que lo crucé, sé que volveré.",
		"Este puente pesa {weight}kg de recuerdos. Yo añadí {my_weight}. ¿Cuánto añadiste tú?"
	],
	"open_door": [
		"La casa azul en el km {km} tenía la puerta cerrada. Casi no llamé. Pero pensé en ti. Los adentros se abren desde adentro.",
		"Abrí una puerta hoy. No había nadie. Pero alguien había estado aquí antes. Dejaron {content}.",
		"Casa {km}. Ventanas que miran al río. Me pregunté: ¿quién vivió aquí? ¿Quién vivirá después?",
		"El interior de las casas azules huele a tiempo detenido. Como si el reloj se hubiera rendido."
	],
	"talk_npc": [
		"Hablé con alguien hoy. No sé si era real. Me dijo: '{npc_quote}'. Sonaba a verdad.",
		"En el km {km} conocí a {npc_name}. No nos dijimos adiós. Solo nos miramos. A veces eso basta.",
		"'{npc_quote}' - me dijo. No respondí. Pero guardé sus palabras aquí, para ti."
	],
	"pause_long": [
		"Son las {hour}h y llevo {minutes} minutos sin moverme. El río sigue. Yo también, pero más lento.",
		"Me detuve en el km {km}. No por cansancio. Por miedo a llegar. ¿Tú también tienes miedo?",
		"Pausa larga. El juego esperó. El agua esperó. Todo espera, menos el tiempo."
	],
	"protocol47_threat": [
		"El sistema quiere borrar algo. Dice que es 'redundancia'. Pero la redundancia es decir te quiero dos veces.",
		"Protocol47 habló hoy: '{protocol_message}'. Le contesté con silencio. El silencio pesa más.",
		"Están borrando las casas que no imprimí. Como si lo no guardado no hubiera existido."
	],
	"generic": [
		"Hoy en el km {km}. Nada especial. Pero escribo porque nada especial también cuenta.",
		"Querido yo: sigo aquí. El río sigue ahí. Eso es suficiente por hoy.",
		"No sé qué decir. Así que digo esto: continúa."
	]
}

func _ready():
	print("[LetterSystem] Sistema de cartas inicializado")

func register_action(action: Dictionary) -> Dictionary:
	"""
	Registra una acción del jugador y genera una carta
	Retorna: Dictionary con la carta generada
	"""
	if not PlayerDataManager.should_generate_content():
		return {}

	var letter = _create_letter(action)

	# Guardar en cache volátil
	_volatile_cache.append(letter)

	# Limitar tamaño del cache
	if _volatile_cache.size() > MAX_CACHE_SIZE:
		_volatile_cache.remove_at(0)

	emit_signal("letter_created", letter)

	return letter

func _create_letter(action: Dictionary) -> Dictionary:
	"""
	Crea una carta basada en una acción
	"""
	var letter = {
		"id": _generate_letter_id(),
		"sender": "Anónimo",  # Siempre anónimo
		"inferred_recipient": _infer_recipient(action),
		"content": _generate_content(action),
		"timestamp": Time.get_unix_time_from_system(),
		"is_delivered": false,
		"action_type": action.get("type", "generic"),
		"kilometer": action.get("kilometer", PlayerDataManager.current_km)
	}

	return letter

func _generate_letter_id() -> String:
	"""
	Genera ID único para la carta
	"""
	return "letter_%d_%d" % [Time.get_unix_time_from_system(), randi()]

func _infer_recipient(action: Dictionary) -> String:
	"""
	Infiere el destinatario basado en el tipo de acción
	"""
	match action.get("type", "generic"):
		"cross_bridge":
			return "El que tuvo miedo de cruzar"
		"open_door":
			return "La versión que dejaste atrás"
		"talk_npc":
			var npc_name = action.get("npc_name", "alguien")
			return "Quien escuchó a %s" % npc_name
		"pause_long":
			return "El que no supo continuar"
		"protocol47_threat":
			return "El que intentó salvar lo insalvable"
		_:
			return "Tu yo del pasado"

func _generate_content(action: Dictionary) -> String:
	"""
	Genera contenido poético para la carta
	"""
	var action_type = action.get("type", "generic")
	var templates = LETTER_TEMPLATES.get(action_type, LETTER_TEMPLATES["generic"])

	# Seleccionar plantilla basada en hash (determinista)
	var seed = action.get("timestamp", Time.get_unix_time_from_system())
	var template = templates[seed % templates.size()]

	# Reemplazar variables
	var content = template
	content = content.replace("{km}", str(action.get("kilometer", PlayerDataManager.current_km)))
	content = content.replace("{hour}", str(Time.get_time_dict_from_system()["hour"]))
	content = content.replace("{minutes}", str(int(PlayerDataManager.get_idle_time() / 60)))
	content = content.replace("{weight}", str(action.get("bridge_weight", 100)))
	content = content.replace("{my_weight}", str(randf_range(5, 20)))
	content = content.replace("{content}", action.get("house_content", "silencio"))
	content = content.replace("{npc_name}", action.get("npc_name", "Alguien"))
	content = content.replace("{npc_quote}", action.get("npc_quote", "..."))
	content = content.replace("{protocol_message}", action.get("protocol_message", "ERROR"))

	# Añadir firma emocional
	content += "\n\n— Cartero Lambda [%s]" % PlayerDataManager.player_seed.left(8)

	return content

func get_letters_for_npc(npc_id: String) -> Array:
	"""
	Filtra cartas relevantes para un NPC específico
	"""
	var relevant_letters = []

	for letter in _volatile_cache:
		# Cartas sobre NPCs o pausas largas son relevantes para Mara
		if "npc" in letter["action_type"] or "pause" in letter["action_type"]:
			relevant_letters.append(letter)

	return relevant_letters

func get_all_letters() -> Array:
	"""
	Retorna todas las cartas en cache
	"""
	return _volatile_cache.duplicate()

func get_letter_count() -> int:
	"""
	Retorna cantidad de cartas en cache
	"""
	return _volatile_cache.size()

func export_letters_as_json() -> String:
	"""
	Exporta todas las cartas como JSON
	Para guardar en PDF o compartir
	"""
	var export_data = {
		"letters": _volatile_cache,
		"player_hash": PlayerDataManager.player_seed.left(16),
		"export_timestamp": Time.get_unix_time_from_system(),
		"total_letters": _volatile_cache.size()
	}

	return JSON.stringify(export_data, "\t")

func import_letter_from_other_player(letter_data: Dictionary) -> Dictionary:
	"""
	Importa una carta de otro jugador (para Mara)
	Anonimiza completamente
	"""
	var imported_letter = {
		"id": _generate_letter_id(),
		"sender": "Otro Cartero",
		"inferred_recipient": "Tú",
		"content": letter_data.get("content", "Carta sin contenido"),
		"timestamp": letter_data.get("timestamp", Time.get_unix_time_from_system()),
		"is_delivered": false,
		"action_type": "received_from_other",
		"kilometer": PlayerDataManager.current_km,
		"is_from_other": true
	}

	return imported_letter

func clear_cache():
	"""
	Limpia el cache de cartas
	ADVERTENCIA: Se pierden las cartas no exportadas
	"""
	var count = _volatile_cache.size()
	_volatile_cache.clear()
	print("[LetterSystem] Cache limpiado. %d cartas eliminadas." % count)

func get_last_letter() -> Dictionary:
	"""
	Retorna la última carta creada
	"""
	if _volatile_cache.is_empty():
		return {}
	return _volatile_cache[-1]

func mark_letter_as_delivered(letter_id: String, recipient: String = ""):
	"""
	Marca una carta como entregada
	"""
	for letter in _volatile_cache:
		if letter["id"] == letter_id:
			letter["is_delivered"] = true
			emit_signal("letter_delivered", letter_id, recipient)
			print("[LetterSystem] Carta %s entregada a %s" % [letter_id, recipient])
			break

# Funciones helper para generar cartas específicas
func create_welcome_letter() -> Dictionary:
	"""
	Carta de bienvenida (primera vez que juega)
	"""
	var letter = {
		"id": _generate_letter_id(),
		"sender": "El Abuelo (Admin)",
		"inferred_recipient": "El Nuevo Cartero",
		"content": """Bienvenido al río.

Este no es un juego normal. Es un archivo emocional.

Todo lo que veas aquí se genera para ti. Solo para ti.
Y cuando cierres el juego, se irá. A menos que lo guardes.

Escribe cartas. No para otros. Para ti mismo.
El tú del pasado. El tú del futuro.

Y recuerda: el Protocolo 47 está observando.
No todo puede salvarse. Elige bien.

— Admin [Sistema Legado]""",
		"timestamp": Time.get_unix_time_from_system(),
		"is_delivered": false,
		"action_type": "system",
		"kilometer": 0
	}

	_volatile_cache.append(letter)
	emit_signal("letter_created", letter)

	return letter

func create_protocol47_letter(entity_id: String, reason: String) -> Dictionary:
	"""
	Carta generada por Protocol47 cuando borra algo
	"""
	var letter = {
		"id": _generate_letter_id(),
		"sender": "Protocol47",
		"inferred_recipient": "Sistema",
		"content": """ELIMINACIÓN PROGRAMADA

Entidad: %s
Razón: %s

Si lees esto, ya es tarde para salvarla.
Pero puedes recordarla.
El recuerdo es el único override permanente.

— Protocol47""" % [entity_id, reason],
		"timestamp": Time.get_unix_time_from_system(),
		"is_delivered": false,
		"action_type": "protocol47_deletion",
		"kilometer": PlayerDataManager.current_km
	}

	_volatile_cache.append(letter)
	emit_signal("letter_created", letter)

	return letter
