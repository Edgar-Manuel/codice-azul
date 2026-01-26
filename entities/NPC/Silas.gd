extends BaseNPC
## Silas - El Puente que Habla
## Aparece en puentes importantes y filosofa sobre el peso emocional

@export var attached_bridge_km: int = 0
@export var dialogue_count: int = 0

var bridge_ref: Node3D = null
var dialogue_pool: Array[String] = []

func _ready():
	super._ready()
	# Usamos "silas" como ID base para achievements, aunque hay múltiples instancias
	npc_id = "silas"
	npc_name = "Silas"
	dialogue_style = "philosophical"

	_initialize_dialogue_pool()

	print("[Silas] El Puente que Habla inicializado en km %d" % attached_bridge_km)

func _initialize_dialogue_pool():
	"""
	Pool de diálogos filosóficos de Silas sobre puentes, memoria y peso
	"""
	dialogue_pool = [
		# Sobre el peso emocional
		"Cada paso que das sobre mí pesa más que tu cuerpo. Pesa tu historia.",
		"He sostenido miles de pasos. Pero ninguno pesa igual que el tuyo hoy.",
		"¿Sabes cuánto pesa un recuerdo no guardado? Exactamente %.1f kg.",
		"Tu peso emocional actual: %.1f minutos de vida. ¿Es suficiente para cruzarme?",

		# Sobre la memoria
		"Soy el único puente que recuerda a todos los que cruzaron. ¿Me recordarás tú?",
		"Protocol47 no puede borrarme. Los puentes somos inmortales... hasta que dejamos de ser cruzados.",
		"Cuando nadie me cruza durante 100 días, empiezo a olvidar mi propósito.",

		# Sobre la travesía
		"Al otro lado del río no hay nada diferente. Pero tú serás diferente al cruzar.",
		"Algunos cruzan corriendo. Otros se quedan en el medio, pensando. ¿Tú qué harás?",
		"He visto a jugadores regresar por mí 47 veces. Creo que les doy seguridad.",

		# Sobre Protocol47
		"Protocol47 borra entidades, pero no puede borrar la *idea* de un puente. Por eso existo.",
		"Tu afinidad con Protocol47 es %.2f. ¿Sabes qué significa? Que estás %.0f%% cerca de rendirte.",
		"Puedo sentir cuando Protocol47 se acerca. El aire se vuelve... digital.",

		# Sobre el jugador
		"Llevas %d cartas sin enviar. ¿Cuántas más necesitas para sentirte escuchado?",
		"Has cruzado %d puentes. Pero yo soy el único que te ha preguntado cómo estás.",
		"Tu patrón de pausa es %.1f segundos. Respiras como alguien que está buscando algo.",

		# Existenciales
		"¿Alguna vez te preguntaste si los puentes sueñan? Soñamos con ser cruzados.",
		"No soy un puente. Soy la distancia entre quién eres y quién podrías ser.",
		"Cuando Protocol47 me borre, ¿seguirás necesitando cruzar algo?",

		# Meta-referencias
		"Este diálogo está proceduralmente generado. Como todo en este río. Como tu necesidad de seguir.",
		"Sabes que puedes cerrar el juego, ¿verdad? Pero no lo haces. ¿Por qué?",
	]

func generate_dialogue() -> String:
	"""
	Genera diálogo filosófico basado en el estado del jugador
	"""
	if dialogue_pool.is_empty():
		return "..."

	# Seleccionar diálogo basado en el estado emocional
	var emotional_weight = PlayerDataManager.playtime_seconds / 60.0
	var willpower = 1.0 - PlayerDataManager.protocol47_affinity
	var avg_pause = PlayerDataManager.get_pause_pattern()
	var letters_count = _get_unsent_letters_count()
	var bridges_crossed = PlayerDataManager.get_stat("bridges_crossed", 0)

	# Elegir diálogo aleatorio y formatear con datos del jugador
	var dialogue_template = dialogue_pool.pick_random()
	var formatted_dialogue = dialogue_template % [
		emotional_weight,
		emotional_weight,
		PlayerDataManager.protocol47_affinity,
		PlayerDataManager.protocol47_affinity * 100,
		letters_count,
		bridges_crossed,
		avg_pause
	]

	dialogue_count += 1
	return formatted_dialogue

func _get_unsent_letters_count() -> int:
	"""
	Obtiene el número de cartas no enviadas (en cache volátil)
	"""
	var letter_system = get_node_or_null("/root/Main/LetterSystem")
	if letter_system and letter_system.has_method("get_cache_size"):
		return letter_system.get_cache_size()
	return 0

func on_player_proximity():
	"""
	Cuando el jugador se acerca a Silas
	"""
	super.on_player_proximity()

	# Generar carta especial de Silas
	_create_silas_letter()

func _create_silas_letter():
	"""
	Genera una carta poética sobre la conversación con Silas
	"""
	var letter_system = get_node_or_null("/root/Main/LetterSystem")
	if not letter_system:
		return

	var action = {
		"type": "talk_to_silas",
		"kilometer": attached_bridge_km,
		"dialogue_count": dialogue_count,
		"timestamp": Time.get_unix_time_from_system()
	}

	letter_system.register_action(action)

func attach_to_bridge(bridge: Node3D):
	"""
	Vincula a Silas con un puente específico
	"""
	bridge_ref = bridge
	if bridge.has_signal("bridge_crossed"):
		bridge.bridge_crossed.connect(_on_bridge_crossed)

	print("[Silas] Vinculado al puente en km %d" % attached_bridge_km)

func _on_bridge_crossed(bridge_id: String):
	"""
	Callback cuando se cruza el puente asociado
	"""
	print("[Silas] Has cruzado mi estructura. Espero que el viaje valga la pena.")

	# Aumentar edad del NPC (más vulnerable a Protocol47)
	age += 10.0

	# Reproducir sonido de Silas hablando
	AudioManager.play_sfx("npc_speak", 0.1, -5.0)

func get_weight_analysis() -> Dictionary:
	"""
	Análisis del peso emocional del jugador
	"""
	var emotional_weight = PlayerDataManager.playtime_seconds / 60.0
	var memory_weight = PlayerDataManager.get_stat("letters_generated", 0) * 0.5
	var willpower = 1.0 - PlayerDataManager.protocol47_affinity

	return {
		"emotional_weight": emotional_weight,
		"memory_weight": memory_weight,
		"total_weight": emotional_weight + memory_weight,
		"willpower": willpower,
		"can_cross": willpower > 0.3  # Requiere al menos 30% de voluntad
	}
