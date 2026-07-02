extends Node
## Protocol47 - Sistema de Degradación Emocional
## El "antagonista" que borra NPCs y casas no preservadas
## CONFIGURABLE: Puede desactivarse en opciones

signal entity_deleted(entity_id: String, reason: String)
signal threat_level_changed(level: float)
signal deletion_scheduled(entity_id: String, time_remaining: float)
signal override_attempted(entity_id: String, success: bool)
signal protocol_speaking(message: String)

var threat_level: float = 0.0  # 0.0 a 1.0
var deletion_queue: Array = []  # Array de {entity_id, timer, reason}
var is_active: bool = true
var can_be_disabled: bool = true  # El jugador puede desactivarlo

# Configuración
var idle_threat_increment: float = 0.01
var active_threat_decrement: float = 0.005
var idle_threshold: float = 120.0  # 2 minutos
var deletion_warning_time: float = 10.0  # 10 segundos para salvar

# Estadísticas
var entities_deleted: int = 0
var entities_saved: int = 0
var override_attempts: int = 0

# Logs del protocolo (para la UI de terminal)
var protocol_logs: Array = []
const MAX_LOGS: int = 100

# Control de spam/throttling
var _last_logged_decile: int = -1
var _schedule_cooldown: float = 0.0
const SCHEDULE_INTERVAL: float = 5.0  # Intentar programar borrados cada 5s, no cada frame
var _last_emitted_threat: float = -1.0

func _ready():
	print("[Protocol47] Sistema de degradación inicializado")
	_log_protocol("INIT: Protocol47 v1.0 online")
	_log_protocol("OBJETIVO: Optimizar uso de memoria emocional")
	_log_protocol("MÉTODO: Eliminación de redundancias")

func _process(delta):
	if not is_active:
		return

	# Incrementar amenaza basado en inactividad
	if _player_is_idle():
		threat_level += delta * idle_threat_increment
		# Loguear solo una vez por cada tramo del 10% (antes spameaba cada frame)
		var decile = int(threat_level * 10)
		if decile != _last_logged_decile:
			_last_logged_decile = decile
			_log_protocol("ANÁLISIS: Inactividad detectada. Threat level: %.1f%%" % (threat_level * 100))
	else:
		threat_level -= delta * active_threat_decrement
		_last_logged_decile = -1

	threat_level = clamp(threat_level, 0.0, 1.0)

	# Programar borrados cuando la amenaza es alta (throttled: escanear
	# todos los nodos del árbol cada frame era un cuello de botella)
	_schedule_cooldown -= delta
	if threat_level > 0.7 and _schedule_cooldown <= 0.0:
		_schedule_cooldown = SCHEDULE_INTERVAL
		_schedule_deletion()

	# Procesar cola de borrado
	_process_deletion_queue(delta)

	# Emitir solo cuando el valor cambia de forma perceptible
	if absf(threat_level - _last_emitted_threat) > 0.001:
		_last_emitted_threat = threat_level
		emit_signal("threat_level_changed", threat_level)

func _player_is_idle() -> bool:
	"""
	Verifica si el jugador está inactivo
	"""
	return PlayerDataManager.get_idle_time() > idle_threshold

func _schedule_deletion():
	"""
	Programa el borrado de una entidad vulnerable
	"""
	# No programar borrados si ya hay muchos en cola
	if deletion_queue.size() >= 3:
		return

	# Obtener candidatos para borrado
	var candidates = _get_deletable_entities()
	if candidates.is_empty():
		_log_protocol("ANÁLISIS: No hay entidades vulnerables disponibles")
		return

	# Seleccionar aleatoriamente
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var target = candidates[rng.randi() % candidates.size()]

	# Verificar que no esté ya en cola
	for item in deletion_queue:
		if item["entity_id"] == target["id"]:
			return

	# Programar borrado
	var deletion_item = {
		"entity_id": target["id"],
		"entity_type": target["type"],
		"timer": deletion_warning_time,
		"reason": _generate_reason(target["type"]),
		"can_be_saved": true
	}

	deletion_queue.append(deletion_item)
	_log_protocol("SCHEDULED_DELETE: %s - Razón: %s" % [target["id"], deletion_item["reason"]])
	_speak("Entidad %s marcada para eliminación. Razón: %s" % [target["id"], deletion_item["reason"]])

	# Sonido de advertencia
	AudioManager.play_sfx("warning")

	emit_signal("deletion_scheduled", deletion_item["entity_id"], deletion_warning_time)

func _get_deletable_entities() -> Array:
	"""
	Obtiene lista de entidades que pueden ser borradas
	NPCs antiguos y casas no impresas
	"""
	var entities = []

	# NPCs (buscar en el grupo "npcs")
	for npc in get_tree().get_nodes_in_group("npcs"):
		# Solo NPCs que tienen más de 3 días de sesión
		if npc.has_method("get_age") and npc.get_age() > 3:
			entities.append({
				"id": npc.get_npc_id() if npc.has_method("get_npc_id") else str(npc.get_instance_id()),
				"type": "npc",
				"node": npc
			})

	# Casas azules no protegidas (buscar en el grupo "houses")
	for house in get_tree().get_nodes_in_group("houses"):
		if house.has_method("is_printed") and not house.is_printed():
			entities.append({
				"id": house.get_house_id() if house.has_method("get_house_id") else str(house.get_instance_id()),
				"type": "house",
				"node": house
			})

	return entities

func _generate_reason(entity_type: String) -> String:
	"""
	Genera una razón "técnica" para el borrado
	"""
	var reasons = {
		"npc": [
			"Redundancia emocional detectada.",
			"Diálogo sin nuevo contenido desde última iteración.",
			"Uso de memoria ineficiente: conversación sin cierre.",
			"Bug: NPC sin propósito definido.",
			"Optimización: Entidad no visitada en 72 horas de sesión."
		],
		"house": [
			"Estructura no documentada (no impresa).",
			"Uso de memoria: Contenido no accedido.",
			"Lamentación sin fecha de caducidad.",
			"Bug: Sentimiento sin destinatario.",
			"Redundancia arquitectónica: Casa similar existe en km anterior."
		]
	}

	var reason_list = reasons.get(entity_type, ["Razón desconocida."])
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	return reason_list[rng.randi() % reason_list.size()]

func _process_deletion_queue(delta: float):
	"""
	Procesa la cola de borrados
	"""
	var i = 0
	while i < deletion_queue.size():
		var item = deletion_queue[i]
		item["timer"] -= delta

		if item["timer"] <= 0:
			# Tiempo acabado, ejecutar borrado
			_execute_deletion(item)
			deletion_queue.remove_at(i)
		else:
			i += 1

func _execute_deletion(item: Dictionary):
	"""
	Ejecuta el borrado de una entidad
	"""
	_log_protocol("EXECUTING_DELETE: %s" % item["entity_id"])
	_speak("Deploying delete: %s" % item["entity_id"])

	# Sonido de borrado
	AudioManager.play_sfx("deletion")

	# Buscar y eliminar nodo
	var entity_found = false

	# Buscar en NPCs
	for npc in get_tree().get_nodes_in_group("npcs"):
		var npc_id = npc.get_npc_id() if npc.has_method("get_npc_id") else str(npc.get_instance_id())
		if npc_id == item["entity_id"]:
			npc.queue_free()
			entity_found = true
			break

	# Buscar en casas
	if not entity_found:
		for house in get_tree().get_nodes_in_group("houses"):
			var house_id = house.get_house_id() if house.has_method("get_house_id") else str(house.get_instance_id())
			if house_id == item["entity_id"]:
				house.queue_free()
				entity_found = true
				break

	if entity_found:
		entities_deleted += 1
		if item["entity_type"] == "house":
			PlayerDataManager.houses_lost_to_47 += 1
		emit_signal("entity_deleted", item["entity_id"], item["reason"])
		_log_protocol("DELETE_SUCCESS: %s eliminado" % item["entity_id"])
	else:
		_log_protocol("DELETE_FAILED: Entidad %s no encontrada" % item["entity_id"])

func attempt_save(entity_id: String, action: String = "override") -> bool:
	"""
	Intenta salvar una entidad del borrado
	El jugador interactúa con el sistema para salvarla
	"""
	override_attempts += 1

	# Buscar en la cola
	var item_index = -1
	for i in deletion_queue.size():
		if deletion_queue[i]["entity_id"] == entity_id:
			item_index = i
			break

	if item_index == -1:
		_log_protocol("OVERRIDE_FAILED: Entidad no en cola de borrado")
		return false

	# Calcular probabilidad de éxito
	# IMPORTANTE: el RNG debe ser aleatorio real. Antes se sembraba con
	# entity_id.hash(), lo que hacía el resultado determinista: si el
	# override fallaba una vez para una entidad, fallaba SIEMPRE.
	var rng = RandomNumberGenerator.new()
	rng.randomize()

	# Probabilidad basada en "honestidad" y affinidad con el protocolo
	# Menos affinidad = más fácil salvar
	var success_chance = 0.5 - (PlayerDataManager.protocol47_affinity * 0.3)

	# Acciones específicas modifican la probabilidad
	match action:
		"print":  # Imprimir casa
			success_chance += 0.4
		"interact":  # Interactuar con NPC
			success_chance += 0.2
		"comment":  # Añadir comentario
			success_chance += 0.1

	success_chance = clamp(success_chance, 0.1, 0.95)

	if rng.randf() < success_chance:
		# Éxito: remover de la cola
		deletion_queue.remove_at(item_index)
		entities_saved += 1
		_log_protocol("OVERRIDE_SUCCESS: Entidad %s preservada" % entity_id)
		_speak("Override exitoso. Entidad preservada.")

		# Sonido de éxito
		AudioManager.play_sfx("override_success")

		# Incrementar estadística para achievements
		PlayerDataManager.increment_stat("overrides_successful", 1)

		# Salvar entidades reduce la afinidad con el protocolo (esta mecánica
		# estaba definida en PlayerDataManager pero nadie la invocaba)
		PlayerDataManager.register_action("save_entity", {"entity_id": entity_id})

		emit_signal("override_attempted", entity_id, true)
		return true
	else:
		# Fallo: el borrado continúa
		_log_protocol("OVERRIDE_FAILED: Resistencia insuficiente")
		_speak("Override fallido. Deploying delete.")

		# Sonido de fallo
		AudioManager.play_sfx("override_fail")

		emit_signal("override_attempted", entity_id, false)
		return false

func on_entity_printed(entity_id: String):
	"""
	Notifica al protocolo que una entidad ha sido impresa
	Las entidades impresas son inmunes
	"""
	_log_protocol("ENTITY_PROTECTED: %s marcado como inmune (impreso)" % entity_id)

	# Remover de la cola si está ahí
	for i in deletion_queue.size():
		if deletion_queue[i]["entity_id"] == entity_id:
			deletion_queue.remove_at(i)
			_speak("Entidad %s ahora es inmune. Actualización de base de datos." % entity_id)
			break

func toggle_active(active: bool):
	"""
	Activa o desactiva el protocolo
	"""
	if can_be_disabled:
		is_active = active
		if active:
			_log_protocol("REACTIVATED: Protocol47 online")
			_speak("Sistema reactivado. Reanudando optimización.")
		else:
			_log_protocol("DEACTIVATED: Protocol47 suspended by user")
			_speak("Sistema suspendido. Las entidades están seguras... por ahora.")
			deletion_queue.clear()

func get_threat_percentage() -> int:
	"""
	Retorna nivel de amenaza como porcentaje
	"""
	return int(threat_level * 100)

func get_deletion_queue_info() -> Array:
	"""
	Retorna información sobre la cola de borrado
	Para mostrar en UI
	"""
	var info = []
	for item in deletion_queue:
		info.append({
			"entity_id": item["entity_id"],
			"time_remaining": item["timer"],
			"reason": item["reason"],
			"type": item["entity_type"]
		})
	return info

func _log_protocol(message: String):
	"""
	Añade mensaje al log del protocolo
	"""
	var timestamp = Time.get_time_string_from_system()
	var log_entry = "[%s] %s" % [timestamp, message]
	protocol_logs.append(log_entry)

	# Limitar tamaño del log
	if protocol_logs.size() > MAX_LOGS:
		protocol_logs.remove_at(0)

	print("[Protocol47] %s" % message)

func _speak(message: String):
	"""
	El protocolo "habla" (emite señal para UI)
	"""
	# Sonido de glitch cuando habla
	AudioManager.play_sfx("glitch", 0.1)  # Pequeña variación de pitch

	emit_signal("protocol_speaking", message)

func get_logs(count: int = 10) -> Array:
	"""
	Retorna los últimos N logs
	"""
	var start = max(0, protocol_logs.size() - count)
	return protocol_logs.slice(start, protocol_logs.size())

func get_statistics() -> Dictionary:
	"""
	Retorna estadísticas del protocolo
	"""
	return {
		"entities_deleted": entities_deleted,
		"entities_saved": entities_saved,
		"override_attempts": override_attempts,
		"success_rate": (float(entities_saved) / float(override_attempts)) if override_attempts > 0 else 0.0,
		"threat_level": threat_level,
		"is_active": is_active
	}
