extends Node
## AchievementManager - Sistema de Logros
## Rastrea achievements del jugador sin revelar PII

signal achievement_unlocked(achievement_id: String, achievement_data: Dictionary)

# Logros desbloqueados (solo IDs, sin metadata personal)
var unlocked_achievements: Dictionary = {}  # {achievement_id: timestamp}

# Definición de logros
const ACHIEVEMENTS = {
	# Exploración
	"first_steps": {
		"name": "Primeros Pasos",
		"description": "Alcanza el kilómetro 1",
		"condition_type": "kilometer",
		"condition_value": 1
	},
	"marathon": {
		"name": "Maratón",
		"description": "Alcanza el kilómetro 42",
		"condition_type": "kilometer",
		"condition_value": 42
	},
	"century": {
		"name": "Centenario",
		"description": "Alcanza el kilómetro 100",
		"condition_type": "kilometer",
		"condition_value": 100
	},
	"half_thousand": {
		"name": "Medio Millar",
		"description": "Alcanza el kilómetro 500",
		"condition_type": "kilometer",
		"condition_value": 500
	},

	# Puentes
	"bridge_novice": {
		"name": "Aprendiz de Puentes",
		"description": "Cruza 10 puentes",
		"condition_type": "bridges_crossed",
		"condition_value": 10
	},
	"bridge_master": {
		"name": "Maestro de Puentes",
		"description": "Cruza 100 puentes",
		"condition_type": "bridges_crossed",
		"condition_value": 100
	},

	# Casas
	"housewarming": {
		"name": "Casa Nueva",
		"description": "Visita tu primera casa azul",
		"condition_type": "houses_visited",
		"condition_value": 1
	},
	"neighborhood": {
		"name": "Vecindario",
		"description": "Visita 50 casas azules",
		"condition_type": "houses_visited",
		"condition_value": 50
	},

	# Cartas
	"first_letter": {
		"name": "Primera Carta",
		"description": "Genera tu primera carta",
		"condition_type": "letters_generated",
		"condition_value": 1
	},
	"correspondent": {
		"name": "Corresponsal",
		"description": "Genera 25 cartas",
		"condition_type": "letters_generated",
		"condition_value": 25
	},
	"epistolary": {
		"name": "Epistolar",
		"description": "Genera 100 cartas",
		"condition_type": "letters_generated",
		"condition_value": 100
	},

	# Protocol47
	"first_override": {
		"name": "Primera Resistencia",
		"description": "Salva una entidad de Protocol47",
		"condition_type": "overrides_successful",
		"condition_value": 1
	},
	"rebel": {
		"name": "Rebelde",
		"description": "Salva 10 entidades",
		"condition_type": "overrides_successful",
		"condition_value": 10
	},
	"resistance_leader": {
		"name": "Líder de la Resistencia",
		"description": "Salva 50 entidades",
		"condition_type": "overrides_successful",
		"condition_value": 50
	},

	# Tiempo
	"hour_walker": {
		"name": "Caminante de una Hora",
		"description": "Juega durante 1 hora",
		"condition_type": "playtime_minutes",
		"condition_value": 60
	},
	"marathon_player": {
		"name": "Jugador Maratónico",
		"description": "Juega durante 5 horas",
		"condition_type": "playtime_minutes",
		"condition_value": 300
	},
	"dedicated": {
		"name": "Dedicado",
		"description": "Juega durante 10 horas",
		"condition_type": "playtime_minutes",
		"condition_value": 600
	},

	# NPCs
	"meet_remy": {
		"name": "El Reflejo",
		"description": "Encuentra a Remy",
		"condition_type": "npcs_met",
		"condition_value": {"remy": true}
	},
	"meet_silas": {
		"name": "El Puente Parlante",
		"description": "Encuentra a Silas",
		"condition_type": "npcs_met",
		"condition_value": {"silas": true}
	},
	"meet_mara": {
		"name": "La Cartero Anónima",
		"description": "Encuentra a Mara",
		"condition_type": "npcs_met",
		"condition_value": {"mara": true}
	},

	# Especiales
	"night_owl": {
		"name": "Búho Nocturno",
		"description": "Juega a medianoche",
		"condition_type": "special_time",
		"condition_value": "midnight"
	},
	"early_bird": {
		"name": "Madrugador",
		"description": "Juega al amanecer",
		"condition_type": "special_time",
		"condition_value": "dawn"
	},
	"pattern_seeker": {
		"name": "Buscador de Patrones",
		"description": "Descubre 3 tipos de kilómetros especiales",
		"condition_type": "special_kms_found",
		"condition_value": 3
	},

	# Meta
	"first_print": {
		"name": "Permanencia",
		"description": "Imprime tu primera casa azul",
		"condition_type": "houses_printed",
		"condition_value": 1
	},
	"archivist": {
		"name": "Archivista",
		"description": "Imprime 10 casas azules",
		"condition_type": "houses_printed",
		"condition_value": 10
	}
}

func _ready():
	print("[AchievementManager] Sistema de logros inicializado")
	_load_achievements()

func check_achievement(achievement_id: String) -> bool:
	"""
	Verifica si un logro debe desbloquearse
	"""
	if unlocked_achievements.has(achievement_id):
		return false  # Ya desbloqueado

	if not ACHIEVEMENTS.has(achievement_id):
		return false  # Logro no existe

	var achievement = ACHIEVEMENTS[achievement_id]
	var condition_type = achievement["condition_type"]
	var condition_value = achievement["condition_value"]

	var met = false

	match condition_type:
		"kilometer":
			met = PlayerDataManager.current_km >= condition_value
		"bridges_crossed":
			met = PlayerDataManager.get_stat("bridges_crossed", 0) >= condition_value
		"houses_visited":
			met = PlayerDataManager.get_stat("houses_visited", 0) >= condition_value
		"letters_generated":
			met = PlayerDataManager.get_stat("letters_generated", 0) >= condition_value
		"overrides_successful":
			met = PlayerDataManager.get_stat("overrides_successful", 0) >= condition_value
		"playtime_minutes":
			met = (PlayerDataManager.playtime_seconds / 60.0) >= condition_value
		"houses_printed":
			met = PlayerDataManager.get_stat("houses_printed", 0) >= condition_value
		"special_kms_found":
			met = PlayerDataManager.get_stat("special_kms_found", 0) >= condition_value
		"npcs_met":
			for npc_id in condition_value.keys():
				if not PlayerDataManager.get_stat("npc_met_%s" % npc_id, false):
					return false
			met = true
		"special_time":
			met = _check_special_time(condition_value)

	if met:
		unlock_achievement(achievement_id)

	return met

func unlock_achievement(achievement_id: String):
	"""
	Desbloquea un logro
	"""
	if unlocked_achievements.has(achievement_id):
		return  # Ya desbloqueado

	unlocked_achievements[achievement_id] = Time.get_unix_time_from_system()

	var achievement = ACHIEVEMENTS.get(achievement_id, {})
	print("[AchievementManager] Logro desbloqueado: %s - %s" % [
		achievement.get("name", "Desconocido"),
		achievement.get("description", "")
	])

	emit_signal("achievement_unlocked", achievement_id, achievement)

	# Generar carta especial
	_generate_achievement_letter(achievement_id, achievement)

	# Guardar progreso
	_save_achievements()

func _check_special_time(time_type: String) -> bool:
	"""
	Verifica condiciones basadas en hora
	"""
	var time_dict = Time.get_time_dict_from_system()
	var hour = time_dict["hour"]

	match time_type:
		"midnight":
			return hour == 0
		"dawn":
			return hour >= 5 and hour <= 7
		_:
			return false

func check_all_achievements():
	"""
	Verifica todos los logros no desbloqueados
	"""
	for achievement_id in ACHIEVEMENTS.keys():
		check_achievement(achievement_id)

func get_achievement_progress(achievement_id: String) -> float:
	"""
	Retorna el progreso hacia un logro (0.0 a 1.0)
	"""
	if unlocked_achievements.has(achievement_id):
		return 1.0

	if not ACHIEVEMENTS.has(achievement_id):
		return 0.0

	var achievement = ACHIEVEMENTS[achievement_id]
	var condition_type = achievement["condition_type"]
	var condition_value = achievement["condition_value"]

	var current_value = 0.0

	match condition_type:
		"kilometer":
			current_value = PlayerDataManager.current_km
		"bridges_crossed":
			current_value = PlayerDataManager.get_stat("bridges_crossed", 0)
		"houses_visited":
			current_value = PlayerDataManager.get_stat("houses_visited", 0)
		"letters_generated":
			current_value = PlayerDataManager.get_stat("letters_generated", 0)
		"overrides_successful":
			current_value = PlayerDataManager.get_stat("overrides_successful", 0)
		"playtime_minutes":
			current_value = PlayerDataManager.playtime_seconds / 60.0
		"houses_printed":
			current_value = PlayerDataManager.get_stat("houses_printed", 0)
		"special_kms_found":
			current_value = PlayerDataManager.get_stat("special_kms_found", 0)
		_:
			# Condiciones no numéricas (npcs_met, special_time): sin progreso parcial
			return 0.0

	if float(condition_value) <= 0.0:
		return 0.0

	return min(current_value / float(condition_value), 1.0)

func get_unlocked_count() -> int:
	"""
	Retorna cantidad de logros desbloqueados
	"""
	return unlocked_achievements.size()

func get_total_count() -> int:
	"""
	Retorna cantidad total de logros
	"""
	return ACHIEVEMENTS.size()

func is_unlocked(achievement_id: String) -> bool:
	"""
	Verifica si un logro está desbloqueado
	"""
	return unlocked_achievements.has(achievement_id)

func _generate_achievement_letter(achievement_id: String, achievement: Dictionary):
	"""
	Genera una carta cuando se desbloquea un logro
	"""
	var letter_system = get_node_or_null("/root/Main/LetterSystem")
	if not letter_system:
		return

	letter_system.register_action({
		"type": "achievement_milestone",
		"achievement_id": achievement_id,
		"achievement_name": achievement.get("name", "Logro"),
		"kilometer": PlayerDataManager.current_km,
		"timestamp": Time.get_unix_time_from_system()
	})

func _save_achievements():
	"""
	Guarda logros en el archivo de guardado
	"""
	PlayerDataManager.save_data["achievements"] = unlocked_achievements
	PlayerDataManager.save_game()

func _load_achievements():
	"""
	Carga logros del archivo de guardado
	"""
	if PlayerDataManager.save_data.has("achievements"):
		unlocked_achievements = PlayerDataManager.save_data["achievements"]
		print("[AchievementManager] Cargados %d logros" % unlocked_achievements.size())

func get_achievement_data(achievement_id: String) -> Dictionary:
	"""
	Retorna datos de un logro específico
	"""
	return ACHIEVEMENTS.get(achievement_id, {})

func get_all_achievements() -> Dictionary:
	"""
	Retorna todos los logros
	"""
	return ACHIEVEMENTS.duplicate()
