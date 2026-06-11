extends Node
## RiverGenerator - Motor de Generación Procedural del Río
## Genera biomas, puentes y casas azules basado en semillas anónimas

signal river_section_generated(km: int, section: Dictionary)
signal biome_changed(biome_name: String, km: int)

# Definición de biomas emocionales
const BIOMES = {
	0:   {"name": "Delta de los Primeros Pasos", "color": Color(0.9, 0.9, 1.0), "music_mood": "hopeful"},
	47:  {"name": "Cataratas del Silencio", "color": Color(0.1, 0.1, 0.3), "music_mood": "silent"},
	100: {"name": "Pantano de las Cartas Sin Enviar", "color": Color(0.2, 0.4, 0.3), "music_mood": "regretful"},
	256: {"name": "Isla del Debug", "color": Color(0, 1, 1), "music_mood": "glitch"},
	470: {"name": "Presa Protocolo 47", "color": Color(0.5, 0.5, 0.5), "music_mood": "threatening"}
}

# Números mágicos para eventos especiales
const MAGIC_NUMBERS = {
	"primes": [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61, 67, 71, 73, 79, 83, 89, 97],
	"powers_of_2": [1, 2, 4, 8, 16, 32, 64, 128, 256, 512],
	"fibonacci": [1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233, 377],
	"cultural": [47, 100, 365, 470]  # Números con significado en el juego
}

# Cache de secciones generadas (volátil, solo en RAM)
# Limitado: sin tope crecía indefinidamente durante sesiones largas
var _section_cache: Dictionary = {}
const MAX_CACHED_SECTIONS: int = 64
var _current_biome: Dictionary = BIOMES[0]

func _ready():
	print("[RiverGenerator] Motor procedural inicializado")

func generate_river_section(km: int) -> Dictionary:
	"""
	Genera una sección del río para un kilómetro específico
	Retorna: Dictionary con biome, bridge, blue_houses, weather, npc_chance
	"""
	# Verificar cache
	if _section_cache.has(km):
		return _section_cache[km]

	var today_seed = PlayerDataManager.get_today_seed()
	var rng = RandomNumberGenerator.new()
	rng.seed = (today_seed + str(km)).hash()

	# Calcular importancia del kilómetro
	var importance = _calculate_importance(km, rng)

	# Generar sección
	var section = {
		"kilometer": km,
		"biome": _get_biome(km),
		"bridge": _generate_bridge(km, importance, rng),
		"blue_houses": _generate_houses(km, importance, rng),
		"weather": _generate_weather(km, rng),
		"npc_chance": importance * 0.3,
		"importance": importance
	}

	# Guardar en cache, expulsando las secciones más lejanas si está lleno
	# (la generación es determinista por semilla, así que regenerar es barato)
	if _section_cache.size() >= MAX_CACHED_SECTIONS:
		var farthest_km: int = km
		var max_distance: int = -1
		for cached_km in _section_cache.keys():
			var distance = absi(cached_km - km)
			if distance > max_distance:
				max_distance = distance
				farthest_km = cached_km
		_section_cache.erase(farthest_km)
	_section_cache[km] = section

	# Emitir señales
	if section["biome"]["name"] != _current_biome["name"]:
		_current_biome = section["biome"]
		emit_signal("biome_changed", _current_biome["name"], km)

	emit_signal("river_section_generated", km, section)

	return section

func _calculate_importance(km: int, rng: RandomNumberGenerator) -> float:
	"""
	Calcula la importancia de un kilómetro específico
	Números mágicos tienen mayor importancia
	"""
	# Números culturales (storyline beats)
	if km in MAGIC_NUMBERS["cultural"]:
		return 1.0

	# Números primos
	if _is_prime(km):
		return 0.8

	# Potencias de 2
	if km > 0 and (km & (km - 1)) == 0:
		return 0.7

	# Fibonacci
	if km in MAGIC_NUMBERS["fibonacci"]:
		return 0.75

	# Aleatorio bajo
	return rng.randf_range(0.1, 0.4)

func _is_prime(n: int) -> bool:
	"""
	Verifica si un número es primo
	"""
	if n < 2:
		return false
	if n == 2:
		return true
	if n % 2 == 0:
		return false

	var i = 3
	while i * i <= n:
		if n % i == 0:
			return false
		i += 2

	return true

func _get_biome(km: int) -> Dictionary:
	"""
	Determina el bioma para un kilómetro específico
	"""
	# Buscar el bioma más cercano por debajo del km actual
	var biome_km = 0
	for key in BIOMES.keys():
		if key <= km and key > biome_km:
			biome_km = key

	return BIOMES[biome_km]

func _generate_bridge(km: int, importance: float, rng: RandomNumberGenerator) -> Dictionary:
	"""
	Genera un puente para el kilómetro
	Puentes más importantes son más frágiles (paradoja emocional)
	"""
	var materials = ["wood", "stone", "rope", "memory"]  # "memory" = puentes especiales
	var material_index = int(importance * (materials.size() - 1))

	var bridge = {
		"id": "bridge_%d" % km,
		"material": materials[material_index] if importance < 0.9 else "memory",
		"state": "ruin" if km > 500 else "stable",
		"name": _generate_bridge_name(km, importance),
		"crossed": false,
		"weight_limit": 100.0 - (importance * 20),  # Más importante = más frágil
		"position": Vector3(0, 0, km * 10.0),  # Cada km = 10 unidades
		"has_dialogue": importance > 0.7  # Puentes importantes hablan (Silas)
	}

	return bridge

func _generate_bridge_name(km: int, importance: float) -> String:
	"""
	Genera nombres poéticos para puentes
	"""
	if km == 47:
		return "Puente del Protocolo"
	elif km == 100:
		return "Puente de las Cien Cartas"
	elif km == 256:
		return "Puente de Bits"
	elif _is_prime(km):
		return "Puente de los %d Intentos" % km
	else:
		var names = [
			"Puente Olvidado",
			"Paso de la Memoria",
			"Cruce del Ayer",
			"Vado de las Pausas",
			"Puente sin Nombre #%d" % km
		]
		return names[km % names.size()]

func _generate_houses(km: int, importance: float, rng: RandomNumberGenerator) -> Array:
	"""
	Genera casas azules para el kilómetro
	Más importancia = más casas
	"""
	var houses = []
	var house_count = int(importance * 4) + rng.randi_range(1, 2)

	for i in house_count:
		# Distribución lateral en las orillas, nunca dentro del río (|x| < 12)
		var side = 1.0 if rng.randf() < 0.5 else -1.0
		var house = {
			"id": "house_%d_%d" % [km, i],
			"color": _generate_blue_color(km, i, rng),
			"is_open": false,
			"is_printed": false,  # Inmune al Protocolo 47 si se imprime
			"is_golden": false,   # Casas reimportadas son doradas
			"contains": _generate_house_content(km, i, importance, rng),
			"position": Vector3(
				side * rng.randf_range(12.0, 46.0),
				0,
				km * 10.0 + (i * 3.5)      # A lo largo del río
			),
			"importance": importance
		}
		houses.append(house)

	return houses

func _generate_blue_color(km: int, index: int, rng: RandomNumberGenerator) -> Color:
	"""
	Genera tonalidades de azul que cambian con la hora del día
	El río se siente "vivo"
	"""
	var hour = Time.get_time_dict_from_system()["hour"]

	# Variación basada en hora (día/noche)
	var r = 0.1 + (hour / 24.0) * 0.2
	var g = 0.3 + (km % 100) / 100.0
	var b = 0.8 - (index * 0.05)

	# Añadir ruido procedural
	r += rng.randf_range(-0.1, 0.1)
	g += rng.randf_range(-0.1, 0.1)
	b += rng.randf_range(-0.05, 0.05)

	return Color(clamp(r, 0, 1), clamp(g, 0, 1), clamp(b, 0.5, 1))

func _generate_house_content(km: int, index: int, importance: float, rng: RandomNumberGenerator) -> String:
	"""
	Genera contenido poético para las casas
	Basado en el contexto del kilómetro
	"""
	if importance > 0.8:
		var special_contents = [
			"Una carta sin remitente. La dirección dice: 'Para quien lea esto en el km %d'" % km,
			"Un espejo roto. Los fragmentos muestran diferentes versiones de ti.",
			"Una terminal parpadeante. En la pantalla: 'ESPERANDO COMANDO...'",
			"Una fotografía descolorida de una casa azul. Es esta misma casa.",
			"Un libro con páginas en blanco. Excepto la página %d: 'Continúa.'" % km
		]
		return special_contents[rng.randi() % special_contents.size()]
	else:
		var common_contents = [
			"Una silla mirando por la ventana.",
			"Cartas apiladas, sin abrir.",
			"El sonido del agua, amplificado.",
			"Una puerta que da a otra puerta.",
			"Silencio archivado en cajas."
		]
		return common_contents[rng.randi() % common_contents.size()]

func _generate_weather(km: int, rng: RandomNumberGenerator) -> Dictionary:
	"""
	Genera clima para el kilómetro
	"""
	var weather_types = ["clear", "rain", "mist", "glitch"]
	var weather = weather_types[rng.randi() % weather_types.size()]

	# Biomas especiales tienen clima forzado
	if km >= 47 and km < 52:
		weather = "mist"  # Cataratas del Silencio
	elif km >= 256 and km < 270:
		weather = "glitch"  # Isla del Debug

	return {
		"type": weather,
		"intensity": rng.randf_range(0.3, 1.0),
		"particles_enabled": weather != "clear"
	}

func get_biome_at_km(km: int) -> Dictionary:
	"""
	Retorna el bioma actual sin generar toda la sección
	"""
	return _get_biome(km)

func export_section(km_start: int, km_end: int) -> Dictionary:
	"""
	Exporta una sección del río para compartir (Workshop)
	"""
	var sections = []
	for km in range(km_start, km_end + 1):
		sections.append(generate_river_section(km))

	return {
		"km_range": [km_start, km_end],
		"sections": sections,
		"player_hash": PlayerDataManager.player_seed.left(16),
		"export_timestamp": Time.get_unix_time_from_system(),
		"version": "0.1.0"
	}

func clear_cache():
	"""
	Limpia el cache de secciones (para liberar memoria)
	"""
	_section_cache.clear()
	print("[RiverGenerator] Cache limpiado")

func get_cache_size() -> int:
	"""
	Retorna tamaño del cache
	"""
	return _section_cache.size()
