class_name LetterSystem
extends Node
## LetterSystem - Sistema de Generación de Cartas Poéticas
## Genera cartas basadas en acciones del jugador
## CRÍTICO: Las cartas viven solo en RAM, a menos que se exporten

signal letter_created(letter: Dictionary)
signal letter_delivered(letter_id: String, recipient: String)

# Cache volátil de cartas (se pierde al cerrar)
var _volatile_cache: Array = []
const MAX_CACHE_SIZE: int = 100

# Plantillas de contenido poético
const LETTER_TEMPLATES = {
	"cross_bridge": [
		"Hoy crucé el puente {km} y pensé en ti. ¿Lo cruzaste tú también? Te dejé la mitad del puente por si necesitas volver.",
		"Puente {km}. Madera vieja. Cada tabla cruje diferente. La tercera suena como tu nombre.",
		"En el km {km} hay un puente que no sabía que estaba buscando. Ahora que lo crucé, sé que volveré.",
		"Este puente pesa {weight}kg de recuerdos. Yo añadí {my_weight}. ¿Cuánto añadiste tú?",
		"Los puentes no conectan lugares. Conectan versiones de ti mismo. Hoy crucé para ser alguien diferente.",
		"Cada puente es una promesa de que el otro lado existe. Km {km}. Promesa cumplida."
	],
	"open_door": [
		"La casa azul en el km {km} tenía la puerta cerrada. Casi no llamé. Pero pensé en ti. Los adentros se abren desde adentro.",
		"Abrí una puerta hoy. No había nadie. Pero alguien había estado aquí antes. Dejaron {content}.",
		"Casa {km}. Ventanas que miran al río. Me pregunté: ¿quién vivió aquí? ¿Quién vivirá después?",
		"El interior de las casas azules huele a tiempo detenido. Como si el reloj se hubiera rendido.",
		"Cada casa es una pregunta que no te atreves a hacer en voz alta. Hoy la abrí de todos modos.",
		"La puerta crujió. Como si recordara a todos los que entraron antes. Ahora me recuerda a mí."
	],
	"talk_npc": [
		"Hablé con alguien hoy. No sé si era real. Me dijo: '{npc_quote}'. Sonaba a verdad.",
		"En el km {km} conocí a {npc_name}. No nos dijimos adiós. Solo nos miramos. A veces eso basta.",
		"'{npc_quote}' - me dijo. No respondí. Pero guardé sus palabras aquí, para ti.",
		"{npc_name} apareció de la nada. O quizás siempre estuvo ahí y yo no miraba. '{npc_quote}'",
		"Conversaciones que nunca tuvimos pero deberíamos haber tenido. {npc_name} las tuvo por nosotros."
	],
	"talk_to_silas": [
		"Silas me habló desde el puente. No con voz. Con peso. El peso de saber que alguien te ha cruzado antes.",
		"'{npc_quote}' - dijo Silas. Los puentes que hablan dicen verdades que los humanos callan.",
		"Km {km}. Silas. Me preguntó cuánto peso. No en kilos. En minutos vividos. En decisiones no tomadas.",
		"Silas conoce a todos los que cruzaron. Dice que yo soy el número {dialogue_count} hoy. Me pregunto cuántos más vendrán.",
		"Un puente que recuerda. Silas es la prueba de que la memoria puede construirse en madera y cable.",
		"No crucé el puente. El puente me cruzó a mí. Silas entiende esa diferencia."
	],
	"talk_to_remy": [
		"Remy me mostró mi reflejo. No el de hoy. El de hace 3 días. No reconocí a esa persona.",
		"'{npc_quote}' - me dijo Remy, repitiendo mis propias palabras. ¿Las dije yo? ¿O las dijo mi eco?",
		"Encontré a Remy en el km {km}. Número primo. Lugares donde tu yo anterior espera.",
		"Remy no habla. Refleja. Y hoy reflejó algo que no quería ver: que sigo haciendo lo mismo.",
		"Mi reflejo de hace 3 días me mira desde Remy. Le pregunto: ¿estás mejor ahora? No responde."
	],
	"talk_to_mara": [
		"Mara me entregó una carta que no es mía. Es de alguien que no conozco. Pero las palabras son idénticas a las mías.",
		"'{npc_quote}' - Mara siempre dice lo mismo. Como si supiera algo que yo aún no sé.",
		"Recibí una carta anónima. Habla de pausas largas y ríos infinitos. Podría haberla escrito yo.",
		"Mara es el cartero de los carteros. Entrega cartas que nadie envió pero todos escribieron.",
		"Km {km}. Pausa larga. Y Mara apareció. Como si las pausas fueran señales de humo."
	],
	"pause_long": [
		"Son las {hour}h y llevo {minutes} minutos sin moverme. El río sigue. Yo también, pero más lento.",
		"Me detuve en el km {km}. No por cansancio. Por miedo a llegar. ¿Tú también tienes miedo?",
		"Pausa larga. El juego esperó. El agua esperó. Todo espera, menos el tiempo.",
		"A veces parar es más difícil que continuar. Llevo {minutes} minutos aprendiendo eso.",
		"El río no se detiene. Pero yo sí. Y está bien. Respirar también es avanzar.",
		"Pausé porque necesitaba verificar que el mundo sigue existiendo cuando no lo miro."
	],
	"protocol47_threat": [
		"El sistema quiere borrar algo. Dice que es 'redundancia'. Pero la redundancia es decir te quiero dos veces.",
		"Protocol47 habló hoy: '{protocol_message}'. Le contesté con silencio. El silencio pesa más.",
		"Están borrando las casas que no imprimí. Como si lo no guardado no hubiera existido.",
		"Protocol47 no entiende que borrar también es recordar. Porque solo borras lo que una vez importó.",
		"El sistema dice que optimiza. Yo digo que olvida. La diferencia es quién decide qué vale.",
		"Threat level: {threat}%. A veces creo que Protocol47 también tiene miedo. Miedo de quedarse solo."
	],
	"save_override": [
		"Intenté salvar algo del borrado. No sé si funcionó. Pero intentar ya es una forma de guardar.",
		"Override exitoso. Protocol47 cedió. Por ahora. La voluntad pesa más que el código.",
		"Salvé la casa {km} de la eliminación. No porque la necesite. Porque alguien más podría necesitarla.",
		"El sistema me dejó elegir. Elegí recordar. Eso tiene que contar para algo."
	],
	"biome_change": [
		"Crucé la frontera. Bioma anterior: {old_biome}. Bioma nuevo: {new_biome}. Todo cambió y nada cambió.",
		"El río cambió de color en el km {km}. Ahora estoy en {new_biome}. El agua olvida rápido.",
		"Cambio de bioma. La luz es diferente aquí. Como si el tiempo del día no fuera el mismo.",
		"Entré en {new_biome}. El aire sabe distinto. Los recuerdos también."
	],
	"print_house": [
		"Imprimí la casa azul del km {km}. Ahora es dorada. Ahora es eterna. O lo más cercano a eso.",
		"Convertir una casa en PDF es como convertir un recuerdo en fotografía. Nunca es lo mismo, pero es lo mejor que tenemos.",
		"Casa {km} ahora es inmune. Protocol47 no puede tocarla. Hay algo hermoso en hacer permanente lo volátil.",
		"La impresión es un acto de fe. Fe en que el futuro querrá recordar esto."
	],
	"scan_qr": [
		"Escaneé un QR hoy. Era de alguien más. Ahora su casa azul vive en mi río. Compartimos memoria.",
		"Una casa dorada apareció de la nada. No es mía. Es de otro jugador. Pero ahora es nuestra.",
		"QR importado. Km {km}. Es extraño ver la memoria de alguien más como si fuera tuya."
	],
	"first_house": [
		"Mi primera casa azul. Km {km}. No sé qué hacer con ella. Pero saber que existe me da paz.",
		"Encontré la primera casa. Me pregunté: ¿cuántas más hay? ¿Cuántas más necesito?",
		"Casa inaugural. Ventanas cerradas. Puerta abierta. Como una invitación que no pediste."
	],
	"prime_kilometer": [
		"Km {km}. Número primo. Lugares donde las matemáticas tocan lo emocional.",
		"Los números primos son solitarios. Como este kilómetro. Como yo.",
		"Llegué a un número primo. Remy estaba esperando. Los números primos siempre esperan."
	],
	"fibonacci_kilometer": [
		"Fibonacci en el km {km}. La naturaleza procedural del río. Todo está conectado.",
		"Secuencia encontrada. Km {km}. El río es matemática emocional.",
		"Los números de Fibonacci aparecen cuando menos los esperas. Como los recuerdos."
	],
	"power_of_two": [
		"Km {km}. Potencia de 2. Binary. Todo se reduce a 0 o 1. Seguir o parar.",
		"2^n. El río entiende el binario mejor que yo. Sí o no. Aquí o allá.",
		"Potencia de dos alcanzada. El código subyacente se asoma entre las casas."
	],
	"midnight_walk": [
		"Camino a medianoche. El río no tiene horario. El tiempo tampoco debería tenerlo.",
		"00:00h. Km {km}. Hora en que el día no sabe si termina o empieza. Como este viaje.",
		"Medianoche. Las casas azules son negras a esta hora. Pero siguen siendo casas."
	],
	"dawn_arrival": [
		"Llegué al amanecer. Km {km}. La luz nueva hace que todo parezca prometido.",
		"06:00h. Primera luz. El río refleja colores que no existen de noche. Esperanza procedural.",
		"Amanecer en el río. Las sombras se retiran. Yo también debería."
	],
	"achievement_milestone": [
		"Logro desbloqueado: {achievement_name}. Los logros son formas de decir 'estuve aquí'.",
		"Milestone alcanzado en km {km}. No hay trofeo. Solo esta carta. Y eso basta.",
		"{achievement_name} - conseguido. El juego me felicita. Pero yo solo siento cansancio y alivio."
	],
	"generic": [
		"Hoy en el km {km}. Nada especial. Pero escribo porque nada especial también cuenta.",
		"Querido yo: sigo aquí. El río sigue ahí. Eso es suficiente por hoy.",
		"No sé qué decir. Así que digo esto: continúa.",
		"Otro kilómetro. Otra casa. Otro puente. La repetición es una forma de meditación.",
		"Escribo porque si no escribo, el río se siente más vacío de lo que ya está."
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
	
	# Incrementar estadística de cartas generadas
	PlayerDataManager.increment_stat("letters_generated", 1)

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
		"talk_npc", "talk_to_remy", "talk_to_mara":
			var npc_name = action.get("npc_name", "alguien")
			return "Quien escuchó a %s" % npc_name
		"talk_to_silas":
			return "El que pregunta cuánto pesa"
		"pause_long":
			return "El que no supo continuar"
		"protocol47_threat":
			return "El que intentó salvar lo insalvable"
		"save_override":
			return "El que eligió recordar"
		"biome_change":
			return "El viajero de biomas"
		"print_house":
			return "El que hace permanente"
		"scan_qr":
			return "El que comparte memoria"
		"first_house":
			return "El que acaba de empezar"
		"prime_kilometer", "fibonacci_kilometer", "power_of_two":
			return "El que encuentra patrones"
		"midnight_walk":
			return "El insomne"
		"dawn_arrival":
			return "El madrugador"
		"achievement_milestone":
			return "El que celebra en silencio"
		_:
			return "Tu yo del pasado"

func _generate_content(action: Dictionary) -> String:
	"""
	Genera contenido poético para la carta
	"""
	var action_type = action.get("type", "generic")
	var templates = LETTER_TEMPLATES.get(action_type, LETTER_TEMPLATES["generic"])

	# Seleccionar plantilla basada en hash (determinista)
	# int() necesario: el timestamp es float y 'float % int' es un error
	# de runtime que rompía la generación de TODAS las cartas
	var template_seed = int(action.get("timestamp", Time.get_unix_time_from_system()))
	var template = templates[template_seed % templates.size()]

	# Reemplazar variables básicas
	var content = template
	content = content.replace("{km}", str(action.get("kilometer", PlayerDataManager.current_km)))
	content = content.replace("{hour}", str(Time.get_time_dict_from_system()["hour"]))
	content = content.replace("{minutes}", str(int(PlayerDataManager.get_idle_time() / 60)))
	content = content.replace("{weight}", str(action.get("bridge_weight", 100)))
	content = content.replace("{my_weight}", str("%.1f" % randf_range(5, 20)))
	content = content.replace("{content}", action.get("house_content", "silencio"))
	content = content.replace("{npc_name}", action.get("npc_name", "Alguien"))
	content = content.replace("{npc_quote}", action.get("npc_quote", "..."))
	content = content.replace("{protocol_message}", action.get("protocol_message", "ERROR"))

	# Variables nuevas
	content = content.replace("{dialogue_count}", str(action.get("dialogue_count", 1)))
	content = content.replace("{old_biome}", action.get("old_biome", "Desconocido"))
	content = content.replace("{new_biome}", action.get("new_biome", "Desconocido"))
	# {threat} es el nivel de amenaza real de Protocol47 (antes usaba la
	# afinidad del jugador, que es otra métrica distinta)
	content = content.replace("{threat}", str(Protocol47.get_threat_percentage()))
	content = content.replace("{achievement_name}", action.get("achievement_name", "Logro"))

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

func get_cache_size() -> int:
	"""
	Alias para get_letter_count (usado por NPCs)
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
