extends Node3D
## Main - Escena principal del juego
## Genera el río procedural y gestiona los sistemas

@export var render_distance_km: int = 12  # Cuántos km adelante renderizar
@export var cleanup_distance_km: int = 16  # Cuántos km atrás mantener

var letter_system: LetterSystem
var special_events: SpecialEvents
var current_km: int = 0
var loaded_sections: Dictionary = {}  # {km: {bridges: [], houses: []}}
var last_checked_km: int = -1  # Para evitar chequear eventos múltiples veces
var nearby_house: Node3D = null  # Casa más cercana al jugador

@onready var player: CharacterBody3D = $Player
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var directional_light: DirectionalLight3D = $DirectionalLight3D
@onready var environment_director: EnvironmentDirector = $EnvironmentDirector
@onready var terrain: TerrainSystem = $TerrainSystem
@onready var weather_system: WeatherSystem = $WeatherSystem
@onready var export_dialog: Control = $CanvasLayer/ExportDialog
@onready var import_dialog: Control = $CanvasLayer/ImportDialog
@onready var privacy_consent_dialog: Control = $CanvasLayer/PrivacyConsentDialog

# Keyboard shortcuts overlay (cargado dinámicamente)
var keyboard_shortcuts_overlay: Control = null

# Menú de pausa (creado por código)
var pause_menu: Node = null

# Precarga de escenas
var blue_house_scene = preload("res://entities/Structures/BlueHouse.tscn")
var bridge_scene = preload("res://entities/Structures/Bridge.tscn")
var remy_scene = preload("res://entities/NPC/Remy.tscn")
var mara_scene = preload("res://entities/NPC/Mara.tscn")
var silas_scene = preload("res://entities/NPC/Silas.tscn")
var deletion_effect_scene = preload("res://particles/DeletionEffect.tscn")

func _ready():
	print("[Main] Iniciando CODICE AZUL...")

	# Crear instancia del LetterSystem
	letter_system = LetterSystem.new()
	letter_system.name = "LetterSystem"
	add_child(letter_system)

	# Crear instancia del SpecialEvents
	special_events = SpecialEvents.new()
	special_events.name = "SpecialEvents"
	add_child(special_events)

	# Conectar señales ANTES de generar el río: si no, los eventos de la
	# generación inicial (bioma, secciones) se perdían
	_connect_signals()

	# Generar carta de bienvenida (ya con la UI de cartas escuchando).
	# Flag persistente: antes se re-mostraba en cada arranque del primer día
	if not PlayerDataManager.save_data.get("welcome_letter_shown", false):
		letter_system.create_welcome_letter()
		PlayerDataManager.save_data["welcome_letter_shown"] = true

	# Generar secciones iniciales del río
	_generate_initial_river()

	# Aplicar el bioma inicial explícitamente: biome_changed solo se emite al
	# CAMBIAR de bioma, así que sin esto no había música ni gradación de luz
	# (ni nombre de bioma en el HUD) hasta llegar al km 47
	_apply_initial_biome()

	# Cargar keyboard shortcuts overlay
	_setup_keyboard_shortcuts_overlay()

	# Menú de pausa (ESC)
	_setup_pause_menu()

	# Iniciar sonido ambiental del río
	AudioManager.play_ambient("water", true)

	print("[Main] Juego iniciado. Kilómetro actual: %d" % current_km)

func _apply_initial_biome():
	"""
	Aplica iluminación, música y HUD del bioma en el que arranca el jugador
	"""
	var biome = RiverGenerator.get_biome_at_km(current_km)
	var biome_name = biome.get("name", "")
	if biome_name.is_empty():
		return

	_update_lighting_for_biome(biome_name)
	AudioManager.play_music(biome_name, false)

	var hud = get_node_or_null("CanvasLayer/GameHUD")
	if hud and hud.has_method("set_biome_name"):
		hud.set_biome_name(biome_name)

func _connect_signals():
	"""
	Conecta señales de los sistemas
	"""
	RiverGenerator.river_section_generated.connect(_on_river_section_generated)
	RiverGenerator.biome_changed.connect(_on_biome_changed)
	Protocol47.entity_deleted.connect(_on_entity_deleted)
	Protocol47.threat_level_changed.connect(_on_threat_level_changed)
	AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked)

	# Conectar diálogos de exportación/importación
	if export_dialog:
		export_dialog.export_confirmed.connect(_on_house_exported)
		export_dialog.export_cancelled.connect(_on_export_cancelled)
	if import_dialog:
		import_dialog.import_completed.connect(_on_house_imported)
		import_dialog.import_cancelled.connect(_on_import_cancelled)
	if privacy_consent_dialog:
		privacy_consent_dialog.consent_accepted.connect(_on_privacy_consent_accepted)
		privacy_consent_dialog.consent_declined.connect(_on_privacy_consent_declined)

	# Vincular la UI de cartas al LetterSystem (la UI está lista antes de que
	# el sistema exista, así que no puede conectarse sola)
	var letter_ui = get_node_or_null("CanvasLayer/LetterUI")
	if letter_ui and letter_ui.has_method("bind_letter_system"):
		letter_ui.bind_letter_system(letter_system)

func _setup_pause_menu():
	"""
	Crea el menú de pausa (ESC): Continuar / Guardar / Menú principal / Salir
	"""
	var pause_script = load("res://ui/PauseMenu.gd")
	if pause_script:
		pause_menu = pause_script.new()
		add_child(pause_menu)
		print("[Main] Menú de pausa cargado (ESC)")

func _is_modal_open() -> bool:
	"""
	True si hay un diálogo/overlay modal visible: ESC debe cerrarlo a él,
	no abrir el menú de pausa encima
	"""
	for dialog in [export_dialog, import_dialog, privacy_consent_dialog]:
		if dialog and dialog.visible:
			return true
	var letter_ui = get_node_or_null("CanvasLayer/LetterUI")
	if letter_ui and letter_ui.visible:
		return true
	if keyboard_shortcuts_overlay and keyboard_shortcuts_overlay.visible:
		return true
	return false

func _setup_keyboard_shortcuts_overlay():
	"""
	Configura el keyboard shortcuts overlay (F12)
	"""
	var overlay_scene = load("res://ui/KeyboardShortcutsOverlay.tscn")
	if overlay_scene:
		keyboard_shortcuts_overlay = overlay_scene.instantiate()
		# Agregar al CanvasLayer existente
		var canvas_layer = get_node_or_null("CanvasLayer")
		if canvas_layer:
			canvas_layer.add_child(keyboard_shortcuts_overlay)
			print("[Main] Keyboard shortcuts overlay cargado (F12)")

func _generate_initial_river():
	"""
	Genera los primeros kilómetros del río
	"""
	for km in range(0, render_distance_km):
		_load_river_section(km)

func _load_river_section(km: int):
	"""
	Carga una sección del río (puentes y casas)
	"""
	if loaded_sections.has(km):
		return  # Ya está cargada

	print("[Main] Generando km %d..." % km)

	var section = RiverGenerator.generate_river_section(km)

	var section_data = {
		"bridges": [],
		"houses": [],
		"npcs": []
	}

	# Instanciar puente (a nivel del agua; las rampas empalman con las orillas)
	var bridge_data = section["bridge"]
	var bridge = bridge_scene.instantiate()
	bridge.initialize(bridge_data)
	add_child(bridge)
	bridge.position.y = 0.0
	section_data["bridges"].append(bridge)

	# Instanciar casas azules, ancladas a la altura real del terreno
	for house_data in section["blue_houses"]:
		var house = blue_house_scene.instantiate()
		house.initialize(house_data)
		add_child(house)
		house.position.y = terrain.get_height(house.position.x, house.position.z)
		section_data["houses"].append(house)

	# Instanciar NPCs según condiciones
	_spawn_npcs_for_section(km, section, section_data)

	loaded_sections[km] = section_data

func _spawn_npcs_for_section(km: int, section: Dictionary, section_data: Dictionary):
	"""
	Spawns NPCs based on section conditions
	"""
	# Remy aparece en números primos
	if RiverGenerator._is_prime(km):
		var remy = remy_scene.instantiate()
		remy.position = _on_terrain(Vector3(12, 0, km * 10.0))
		add_child(remy)
		section_data["npcs"].append(remy)
		print("[Main] Remy spawned en km %d (primo)" % km)

	# Silas aparece en potencias de 2 (2, 4, 8, 16, 32, 64, 128, 256...)
	if _is_power_of_two(km) and km > 0:
		var silas = silas_scene.instantiate()
		silas.attached_bridge_km = km
		# Posicionar al pie del puente del kilómetro
		silas.position = _on_terrain(Vector3(10.5, 0, km * 10.0 + 2.5))
		add_child(silas)
		section_data["npcs"].append(silas)

		# Vincular Silas al puente de la sección
		if section_data["bridges"].size() > 0:
			silas.attach_to_bridge(section_data["bridges"][0])

		print("[Main] Silas spawned en km %d (potencia de 2)" % km)

	# Mara aparece si el jugador está en pausa larga en kilómetros especiales
	if km % 100 == 0 and PlayerDataManager.get_idle_time() > 120.0:
		var mara = mara_scene.instantiate()
		mara.position = _on_terrain(Vector3(-12, 0, km * 10.0))
		add_child(mara)
		section_data["npcs"].append(mara)
		print("[Main] Mara spawned en km %d (pausa larga)" % km)


func _on_terrain(pos: Vector3) -> Vector3:
	"""
	Ancla una posición a la altura del terreno procedural
	"""
	return Vector3(pos.x, terrain.get_height(pos.x, pos.z), pos.z)

func _is_power_of_two(n: int) -> bool:
	"""
	Verifica si un número es potencia de 2
	"""
	if n <= 0:
		return false
	return (n & (n - 1)) == 0

func _unload_river_section(km: int):
	"""
	Descarga una sección del río para liberar memoria
	"""
	if not loaded_sections.has(km):
		return

	print("[Main] Descargando km %d..." % km)

	var section = loaded_sections[km]

	# Liberar puentes
	for bridge in section["bridges"]:
		if is_instance_valid(bridge):
			bridge.queue_free()

	# Liberar casas
	for house in section["houses"]:
		if is_instance_valid(house):
			house.queue_free()

	# Liberar NPCs
	if section.has("npcs"):
		for npc in section["npcs"]:
			if is_instance_valid(npc):
				npc.queue_free()

	loaded_sections.erase(km)

# Acumulador para detección de casa cercana (10 Hz en vez de cada frame)
var _house_detect_accumulator: float = 0.0
const HOUSE_DETECT_INTERVAL: float = 0.1

func _process(delta):
	if not player:
		return

	# Actualizar kilómetro basado en posición del jugador (nunca negativo)
	current_km = maxi(0, int(player.position.z / 10.0))

	# Carga/descarga de secciones y eventos solo al cambiar de kilómetro
	# (antes se ejecutaba en cada frame, 60 veces por segundo)
	if current_km != last_checked_km:
		_check_special_events(current_km)

		# Cargar secciones adelante
		for km in range(current_km, current_km + render_distance_km):
			_load_river_section(km)

		# Descargar secciones atrás
		for km in loaded_sections.keys():
			if km < current_km - cleanup_distance_km:
				_unload_river_section(km)

		# Aplicar el clima de la sección actual (la generación está cacheada)
		var section = RiverGenerator.generate_river_section(current_km)
		var weather = section.get("weather", {})
		if weather_system and not weather.is_empty():
			weather_system.set_weather(weather.get("type", "clear"), weather.get("intensity", 1.0))

		last_checked_km = current_km

	# Detectar casa más cercana al jugador (throttled a 10 Hz)
	_house_detect_accumulator += delta
	if _house_detect_accumulator >= HOUSE_DETECT_INTERVAL:
		_house_detect_accumulator = 0.0
		_detect_nearby_house()

func _detect_nearby_house():
	"""
	Detecta la casa más cercana al jugador (dentro de 5m)
	"""
	var min_distance = 5.0  # Distancia máxima para interacción
	var closest_house = null
	var closest_dist = min_distance

	# Buscar en secciones cargadas
	for section in loaded_sections.values():
		for house in section.get("houses", []):
			if is_instance_valid(house):
				var dist = player.global_position.distance_to(house.global_position)
				if dist < closest_dist:
					closest_dist = dist
					closest_house = house

	# Avisar al jugador cuando entra en rango de una casa nueva
	# (antes no había ninguna pista de que P imprimía la casa cercana)
	if closest_house != nearby_house and closest_house != null:
		if not closest_house.is_printed():
			var hud = get_node_or_null("CanvasLayer/GameHUD")
			if hud and hud.has_method("show_notification"):
				hud.show_notification("Pulsa P para imprimir esta casa (inmune a Protocol47)", 3.0)

	nearby_house = closest_house

func _check_special_events(km: int):
	"""
	Verifica y procesa eventos especiales para un kilómetro
	"""
	if not special_events:
		return

	var events = special_events.check_for_special_events(km)

	for event in events:
		print("[Main] Evento especial en km %d: %s" % [km, event["type"]])

		# Generar carta para el evento
		special_events.generate_event_letter(event)

		# Mostrar notificación en HUD (si existe)
		var hud = get_node_or_null("CanvasLayer/GameHUD")
		if hud and hud.has_method("show_notification"):
			var message = event["data"].get("message", "Evento especial")
			hud.show_notification(message, 5.0)

	# Verificar achievements en cada cambio de kilómetro
	AchievementManager.check_all_achievements()

func _on_river_section_generated(km: int, section: Dictionary):
	"""
	Callback cuando se genera una sección del río
	"""
	print("[Main] Sección generada: km %d, bioma: %s" % [km, section["biome"]["name"]])

func _on_biome_changed(biome_name: String, km: int):
	"""
	Callback cuando cambia el bioma
	"""
	print("[Main] Nuevo bioma: %s (km %d)" % [biome_name, km])

	# Cambiar iluminación según bioma
	_update_lighting_for_biome(biome_name)

	# Cambiar música según bioma
	AudioManager.play_music(biome_name, true)

func _update_lighting_for_biome(biome_name: String):
	"""
	Delegado al EnvironmentDirector: gradación completa (sol, niebla
	volumétrica, niebla de profundidad) con transición suave
	"""
	if environment_director:
		environment_director.apply_biome(biome_name)

func _on_entity_deleted(entity_id: String, reason: String):
	"""
	Callback cuando Protocol47 borra una entidad
	"""
	print("[Main] Entidad borrada: %s - Razón: %s" % [entity_id, reason])

	# Encontrar la entidad para obtener su posición antes de borrarla
	var entity_position = Vector3.ZERO
	var entity_found = false

	# Buscar en todas las secciones cargadas
	for section in loaded_sections.values():
		# Buscar en casas
		for house in section["houses"]:
			if is_instance_valid(house) and house.house_id == entity_id:
				entity_position = house.global_position
				entity_found = true
				break
		# Buscar en NPCs
		if not entity_found:
			for npc in section["npcs"]:
				if is_instance_valid(npc) and npc.get("npc_id") == entity_id:
					entity_position = npc.global_position
					entity_found = true
					break
		if entity_found:
			break

	# Spawn deletion effect
	if entity_found:
		var deletion_effect = deletion_effect_scene.instantiate()
		deletion_effect.position = entity_position
		add_child(deletion_effect)
		deletion_effect.emitting = true
		# Auto-cleanup sin bloquear este callback con await
		get_tree().create_timer(2.0).timeout.connect(deletion_effect.queue_free)

	# Generar carta de Protocol47
	letter_system.create_protocol47_letter(entity_id, reason)

func _on_threat_level_changed(level: float):
	"""
	Callback cuando cambia el nivel de amenaza.
	El EnvironmentDirector aplica oscurecimiento, desaturación y glitch.
	"""
	if environment_director:
		environment_director.set_threat(level)

	# Sonido de glitch ocasional si la amenaza es muy alta
	if level > 0.8 and randf() < 0.02:
		AudioManager.play_sfx("glitch", 0.3, -15.0)

func _on_achievement_unlocked(achievement_id: String, achievement_data: Dictionary):
	"""
	Callback cuando se desbloquea un logro
	"""
	print("[Main] ¡Logro desbloqueado!: %s - %s" % [
		achievement_data.get("name", "Desconocido"),
		achievement_data.get("description", "")
	])

	# Mostrar notificación en HUD
	var hud = get_node_or_null("CanvasLayer/GameHUD")
	if hud and hud.has_method("show_notification"):
		var message = "🏆 %s: %s" % [
			achievement_data.get("name", "Logro"),
			achievement_data.get("description", "")
		]
		hud.show_notification(message, 7.0)

	# Reproducir sonido de achievement (+5 dB, sin variación de pitch)
	AudioManager.play_ui_sound("button_click", 5.0, 0.0)  # Placeholder

func _input(event):
	# Imprimir casa cercana con "P"
	if event.is_action_pressed("print_house"):
		if nearby_house:
			_try_export_house(nearby_house)

	# Abrir diálogo de importación con "I"
	if event.is_action_pressed("import_house"):
		if import_dialog:
			print("[Main] Abriendo diálogo de importación")
			import_dialog.show_dialog()

	# Guardar juego con F5 (antes era Enter/ui_accept, que también dispara
	# botones y salta cartas: cada pulsación de UI guardaba la partida)
	if event is InputEventKey and event.pressed and event.keycode == KEY_F5:
		print("[Main] Guardando juego...")
		PlayerDataManager.save_game()
		var hud = get_node_or_null("CanvasLayer/GameHUD")
		if hud and hud.has_method("show_notification"):
			hud.show_notification("Partida guardada", 2.0)

	# Debug: mostrar logs de Protocol47 con F9 (antes Backspace, que se
	# disparaba al borrar texto en la terminal)
	if event is InputEventKey and event.pressed and event.keycode == KEY_F9:
		var logs = Protocol47.get_logs(5)
		print("[Main] Últimos logs de Protocol47:")
		for log in logs:
			print("  " + log)

	# Pausa con ESC (solo si no hay ningún diálogo modal abierto)
	if event.is_action_pressed("ui_cancel") and pause_menu and not _is_modal_open():
		pause_menu.toggle()

	# Debug: generar carta manual con F2
	if event is InputEventKey and event.pressed and event.keycode == KEY_F2:
		var action = {
			"type": "generic",
			"kilometer": current_km,
			"timestamp": Time.get_unix_time_from_system()
		}
		var letter = letter_system.register_action(action)
		print("[Main] Carta generada: %s" % letter.get("content", "(sin contenido)"))

func _try_export_house(house: Node3D):
	"""
	Intenta exportar una casa, verificando primero el consentimiento
	"""
	if not house or not export_dialog:
		return

	# Verificar si ya dio consentimiento
	if privacy_consent_dialog and privacy_consent_dialog.has_consent():
		# Ya tiene consentimiento, proceder directamente
		print("[Main] Abriendo diálogo de exportación para casa %s" % house.house_id)
		export_dialog.show_for_house(house)
	else:
		# Mostrar diálogo de consentimiento primero
		print("[Main] Solicitando consentimiento de privacidad")
		privacy_consent_dialog.show_dialog()

func _on_privacy_consent_accepted():
	"""
	Callback cuando el usuario acepta el consentimiento
	"""
	print("[Main] Consentimiento aceptado, procediendo con exportación")

	# Ahora sí, mostrar el diálogo de exportación
	if nearby_house and export_dialog:
		export_dialog.show_for_house(nearby_house)

func _on_privacy_consent_declined():
	"""
	Callback cuando el usuario rechaza el consentimiento
	"""
	print("[Main] Consentimiento rechazado, exportación cancelada")

	# Mostrar notificación
	var hud = get_node_or_null("CanvasLayer/GameHUD")
	if hud and hud.has_method("show_notification"):
		hud.show_notification("Exportación cancelada: consentimiento no otorgado", 4.0)

func _on_house_exported(house: Node3D):
	"""
	Callback cuando se exporta una casa
	"""
	print("[Main] Casa %s exportada exitosamente" % house.house_id)

	# Generar carta sobre la exportación
	letter_system.register_action({
		"type": "print_house",
		"kilometer": house.kilometer,
		"house_id": house.house_id,
		"timestamp": Time.get_unix_time_from_system()
	})

	# Mostrar notificación
	var hud = get_node_or_null("CanvasLayer/GameHUD")
	if hud and hud.has_method("show_notification"):
		hud.show_notification("Casa impresa y guardada como golden!", 5.0)

func _on_export_cancelled():
	"""
	Callback cuando se cancela la exportación
	"""
	print("[Main] Exportación cancelada")

func _on_house_imported(house_data: Dictionary):
	"""
	Callback cuando se importa una casa desde QR
	"""
	var house_id = house_data.get("house_id", "UNKNOWN")
	print("[Main] Casa %s importada desde QR" % house_id)

	# Generar carta sobre la importación
	letter_system.register_action({
		"type": "scan_qr",
		"kilometer": current_km,
		"house_id": house_id,
		"timestamp": Time.get_unix_time_from_system()
	})

	# Mostrar notificación
	var hud = get_node_or_null("CanvasLayer/GameHUD")
	if hud and hud.has_method("show_notification"):
		hud.show_notification("¡Casa Dorada importada! Aparecerá en tu río.", 5.0)

	# La casa aparecerá automáticamente en el próximo load de esa sección
	# ya que BlueHouse.initialize() chequea ExportManager

func _on_import_cancelled():
	"""
	Callback cuando se cancela la importación
	"""
	print("[Main] Importación cancelada")

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# Guardar antes de cerrar
		print("[Main] Cerrando juego...")
		PlayerDataManager.save_game()
		get_tree().quit()
