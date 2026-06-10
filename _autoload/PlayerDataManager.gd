extends Node
## PlayerDataManager - Sistema de Semilla Anónima
## CRÍTICO: NO almacena datos personales identificables (PII)
## Todo se basa en hashes SHA256 irreversibles

signal consent_changed(has_consent: bool)
signal session_started(session_id: String)

var player_seed: String = ""
var session_id: String = ""
var is_anonymous_mode: bool = false
var session_start_time: float = 0.0
var last_input_time: float = 0.0

# Emotional log - solo patrones, NO texto
var emotional_log: Array = []

# Current game state
var current_km: int = 0
var playtime_seconds: float = 0.0
var days_since_first_launch: int = 0
var first_launch_unix: int = 0  # Para calcular days_since_first_launch
var protocol47_affinity: float = 0.0  # 0.0 = pacífico, 1.0 = agresivo

# Performance: cache del seed actual
var _cached_seed: String = ""
var _cached_seed_km: int = -1

# River state
var bridges_crossed: int = 0
var houses_unlocked: int = 0
var houses_lost_to_47: int = 0
var npcs_met: Array = []

# Persistent save data (accesible por otros sistemas)
var save_data: Dictionary = {}

func _ready():
	_generate_anonymous_seed()
	_load_or_create_save()
	session_start_time = Time.get_unix_time_from_system()
	last_input_time = session_start_time
	emit_signal("session_started", session_id)
	print("[PlayerDataManager] Sesión iniciada: %s" % session_id)

func _process(delta):
	playtime_seconds += delta

const SEED_FILE_PATH = "user://player_seed"

func _generate_anonymous_seed():
	"""
	Genera (o recupera) un ID único ANÓNIMO usando hash irreversible.
	NUNCA contiene datos personales.
	CRÍTICO: la semilla debe persistir entre sesiones — antes se regeneraba
	con timestamp+salt en cada arranque, lo que creaba un archivo de guardado
	nuevo cada vez y hacía imposible cargar partidas anteriores.
	"""
	session_id = str(randi() % 999999).pad_zeros(6)

	# Reutilizar semilla persistida si existe
	if FileAccess.file_exists(SEED_FILE_PATH):
		var seed_file = FileAccess.open(SEED_FILE_PATH, FileAccess.READ)
		if seed_file:
			var stored = seed_file.get_as_text().strip_edges()
			seed_file.close()
			if stored.length() == 64:  # SHA256 hex válido
				player_seed = stored
				print("[PlayerDataManager] Semilla recuperada: %s..." % player_seed.left(16))
				return

	# Primera ejecución: generar y persistir
	var hardware_id = OS.get_unique_id()
	var timestamp = Time.get_unix_time_from_system()
	var random_salt = randi()

	# SHA256 -> irreversible
	var raw_string = "%s_%s_%s" % [hardware_id, timestamp, random_salt]
	player_seed = raw_string.sha256_text()

	var seed_file = FileAccess.open(SEED_FILE_PATH, FileAccess.WRITE)
	if seed_file:
		seed_file.store_string(player_seed)
		seed_file.close()

	# Solo mostrar primeros 16 caracteres por seguridad
	print("[PlayerDataManager] Semilla generada: %s..." % player_seed.left(16))

func get_today_seed() -> String:
	"""
	Genera semilla que cambia cada día
	Asegura contenido procedural diferente cada día
	"""
	var date = Time.get_date_string_from_system()
	return (player_seed + date).sha256_text()

func get_current_seed() -> String:
	"""
	Semilla para generación procedural actual
	Usa cache para evitar recalcular SHA256 en cada llamada
	"""
	if _cached_seed_km == current_km and not _cached_seed.is_empty():
		return _cached_seed

	# Recalcular y cachear
	_cached_seed = (player_seed + str(current_km)).sha256_text()
	_cached_seed_km = current_km
	return _cached_seed

func should_generate_content() -> bool:
	"""
	Verifica si el jugador ha dado consentimiento para generación de contenido
	Primera vez: muestra diálogo de consentimiento
	"""
	if not is_anonymous_mode and not FileAccess.file_exists("user://consent_given"):
		# TODO: Mostrar diálogo de consentimiento
		# Por ahora, aceptamos automáticamente en desarrollo
		var file = FileAccess.open("user://consent_given", FileAccess.WRITE)
		if file:
			file.store_string("true")
			file.close()
		return true
	return not is_anonymous_mode

func register_action(action_type: String, data: Dictionary = {}):
	"""
	Registra una acción del jugador para análisis de patrones
	NO guarda datos personales, solo métricas anónimas
	"""
	last_input_time = Time.get_unix_time_from_system()

	# Actualizar affinidad con Protocol47 basado en acciones
	match action_type:
		"cross_bridge":
			bridges_crossed += 1
			protocol47_affinity -= 0.01  # Explorar reduce affinidad
		"open_house":
			houses_unlocked += 1
			protocol47_affinity -= 0.02
		"idle_long":
			protocol47_affinity += 0.05  # Inactividad aumenta affinidad
		"save_entity":
			protocol47_affinity -= 0.1  # Salvar entidades reduce affinidad

	protocol47_affinity = clamp(protocol47_affinity, 0.0, 1.0)

func get_action_from_day(day: int) -> Dictionary:
	"""
	Recupera acciones de un día específico (para NPCs como Remy)
	"""
	for log in emotional_log:
		if log.has("day") and log["day"] == day:
			return log
	return {}

func save_game():
	"""
	Guarda el estado del juego
	CRÍTICO: NO guarda texto de cartas, solo metadatos
	"""
	# Actualizar save_data con estado actual (preservando stats, settings, achievements, etc.)
	save_data["metadata"] = {
		"seed": player_seed,
		"playtime_seconds": playtime_seconds,
		"days_since_first_launch": days_since_first_launch,
		"first_launch_unix": first_launch_unix,
		"protocol47_affinity": protocol47_affinity,
		"last_save_timestamp": Time.get_unix_time_from_system()
	}
	save_data["river_state"] = {
		"current_km": current_km,
		"bridges_crossed": bridges_crossed,
		"houses_unlocked": houses_unlocked,
		"houses_lost_to_47": houses_lost_to_47,
		"npcs_met": npcs_met
	}
	save_data["emotional_log"] = emotional_log
	
	# Asegurar que stats existe
	if not save_data.has("stats"):
		save_data["stats"] = {}

	var save_path = "user://codice_azul_%s.save" % player_seed.left(16)
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data, "\t"))
		file.close()
		print("[PlayerDataManager] Partida guardada: %s" % save_path)
		return true
	else:
		push_error("[PlayerDataManager] Error al guardar partida")
		return false

func _load_or_create_save():
	"""
	Carga partida existente o crea una nueva
	"""
	var save_path = "user://codice_azul_%s.save" % player_seed.left(16)

	if FileAccess.file_exists(save_path):
		var file = FileAccess.open(save_path, FileAccess.READ)
		if file:
			var json_string = file.get_as_text()
			file.close()

			var json = JSON.new()
			var parse_result = json.parse(json_string)

			if parse_result == OK:
				var data = json.get_data()
				_load_from_data(data)
				print("[PlayerDataManager] Partida cargada")
			else:
				push_error("[PlayerDataManager] Error parsing save file")
	else:
		print("[PlayerDataManager] Nueva partida iniciada")
		days_since_first_launch = 0
		first_launch_unix = int(Time.get_unix_time_from_system())

func _load_from_data(data: Dictionary):
	"""
	Carga datos desde save file
	"""
	# Guardar data completa en save_data para acceso por otros sistemas
	save_data = data.duplicate(true)
	
	if data.has("metadata"):
		var meta = data["metadata"]
		playtime_seconds = meta.get("playtime_seconds", 0.0)
		protocol47_affinity = meta.get("protocol47_affinity", 0.0)
		# days_since_first_launch se calcula desde la fecha real del primer
		# arranque (antes se guardaba pero nunca se incrementaba: siempre 0)
		var now = int(Time.get_unix_time_from_system())
		first_launch_unix = int(meta.get("first_launch_unix", now))
		days_since_first_launch = maxi(0, int((now - first_launch_unix) / 86400.0))

	if data.has("river_state"):
		var river = data["river_state"]
		current_km = river.get("current_km", 0)
		bridges_crossed = river.get("bridges_crossed", 0)
		houses_unlocked = river.get("houses_unlocked", 0)
		houses_lost_to_47 = river.get("houses_lost_to_47", 0)
		npcs_met = river.get("npcs_met", [])

	if data.has("emotional_log"):
		emotional_log = data["emotional_log"]
	
	# Inicializar stats si no existe
	if not save_data.has("stats"):
		save_data["stats"] = {}

func get_idle_time() -> float:
	"""
	Retorna tiempo desde último input (para Protocol47)
	"""
	return Time.get_unix_time_from_system() - last_input_time

func get_pause_pattern() -> float:
	"""
	Retorna el patrón de pausa promedio del jugador (usado por NPCs como Silas)
	Calcula el promedio de pausas en el log emocional
	"""
	if emotional_log.is_empty():
		return 0.0
	
	var total_pause = 0.0
	var pause_count = 0
	
	for entry in emotional_log:
		if entry.has("avg_pause_duration"):
			total_pause += entry["avg_pause_duration"]
			pause_count += 1
	
	if pause_count == 0:
		return get_idle_time() / 60.0  # Fallback: tiempo idle actual en minutos
	
	return total_pause / pause_count

func log_emotional_pattern(avg_pause: float, exploration_ratio: float):
	"""
	Registra patrón emocional del jugador
	Solo guarda métricas, NO texto ni contenido personal
	"""
	var log_entry = {
		"day": days_since_first_launch,
		"avg_pause_duration": avg_pause,
		"exploration_ratio": exploration_ratio,
		"timestamp": Time.get_unix_time_from_system()
	}
	emotional_log.append(log_entry)

# ============================================================================
# API PÚBLICA - Funciones usadas por otros sistemas
# ============================================================================

func load_game() -> Dictionary:
	"""
	Retorna los datos del juego guardados (ya cargados en _ready()).
	Usado por: SettingsMenu, MainMenu, UITheme, AchievementManager, ExportManager
	NOTA: no relee el disco — hacerlo pisaba los stats modificados en memoria
	que aún no se habían guardado.
	"""
	return save_data

func get_stat(stat_name: String, default: Variant = 0) -> Variant:
	"""
	Obtiene una estadística del jugador.
	Usado por: AchievementManager para verificar progreso de logros
	"""
	if not save_data.has("stats"):
		save_data["stats"] = {}
	return save_data["stats"].get(stat_name, default)

func increment_stat(stat_name: String, amount: int = 1):
	"""
	Incrementa una estadística del jugador.
	Usado por: ExportManager, BlueHouse, Bridge, Main
	"""
	if not save_data.has("stats"):
		save_data["stats"] = {}
	
	var current = save_data["stats"].get(stat_name, 0)
	save_data["stats"][stat_name] = current + amount
	
	print("[PlayerDataManager] Stat '%s' incrementado: %d -> %d" % [stat_name, current, current + amount])

func set_stat(stat_name: String, value: Variant):
	"""
	Establece el valor de una estadística.
	"""
	if not save_data.has("stats"):
		save_data["stats"] = {}
	save_data["stats"][stat_name] = value
