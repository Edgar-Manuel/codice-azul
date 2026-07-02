extends Node
## TestSuite - Pruebas básicas para verificar que los sistemas funcionan
## Ejecutar como escena para ver resultados en consola

func _ready():
	print("=".repeat(60))
	print("CODICE AZUL - TEST SUITE")
	print("=".repeat(60))
	print("")
	
	var tests_passed = 0
	var tests_failed = 0
	
	# Test 1: PlayerDataManager
	print("[TEST] PlayerDataManager...")
	if _test_player_data_manager():
		tests_passed += 1
		print("  ✅ PASSED")
	else:
		tests_failed += 1
		print("  ❌ FAILED")
	
	# Test 2: AchievementManager
	print("[TEST] AchievementManager...")
	if _test_achievement_manager():
		tests_passed += 1
		print("  ✅ PASSED")
	else:
		tests_failed += 1
		print("  ❌ FAILED")
	
	# Test 3: Protocol47
	print("[TEST] Protocol47...")
	if _test_protocol47():
		tests_passed += 1
		print("  ✅ PASSED")
	else:
		tests_failed += 1
		print("  ❌ FAILED")
	
	# Test 4: RiverGenerator
	print("[TEST] RiverGenerator...")
	if _test_river_generator():
		tests_passed += 1
		print("  ✅ PASSED")
	else:
		tests_failed += 1
		print("  ❌ FAILED")
	
	# Test 5: AudioManager
	print("[TEST] AudioManager...")
	if _test_audio_manager():
		tests_passed += 1
		print("  ✅ PASSED")
	else:
		tests_failed += 1
		print("  ❌ FAILED")
	
	# Test 6: ExportManager
	print("[TEST] ExportManager...")
	if _test_export_manager():
		tests_passed += 1
		print("  ✅ PASSED")
	else:
		tests_failed += 1
		print("  ❌ FAILED")
	
	# Test 7: UITheme
	print("[TEST] UITheme...")
	if _test_theme():
		tests_passed += 1
		print("  ✅ PASSED")
	else:
		tests_failed += 1
		print("  ❌ FAILED")

	# Test 8: LetterSystem
	print("[TEST] LetterSystem...")
	if _test_letter_system():
		tests_passed += 1
		print("  ✅ PASSED")
	else:
		tests_failed += 1
		print("  ❌ FAILED")

	# Test 9: SpecialEvents
	print("[TEST] SpecialEvents...")
	if _test_special_events():
		tests_passed += 1
		print("  ✅ PASSED")
	else:
		tests_failed += 1
		print("  ❌ FAILED")

	# Resumen
	print("")
	print("=".repeat(60))
	print("RESULTADOS: %d passed, %d failed" % [tests_passed, tests_failed])
	print("=".repeat(60))
	
	if tests_failed == 0:
		print("🎉 Todos los tests pasaron!")
	else:
		print("⚠️ Algunos tests fallaron. Revisa los errores arriba.")

func _test_player_data_manager() -> bool:
	# Verificar que las funciones existen y funcionan
	var success = true
	
	# Test load_game
	var data = PlayerDataManager.load_game()
	if not data is Dictionary:
		print("    - load_game() no retorna Dictionary")
		success = false
	
	# Test get_stat
	var stat = PlayerDataManager.get_stat("test_stat", 42)
	if stat != 42:
		print("    - get_stat() no retorna valor default correcto")
		success = false
	
	# Test increment_stat
	PlayerDataManager.increment_stat("test_stat_increment", 5)
	var after = PlayerDataManager.get_stat("test_stat_increment", 0)
	if after != 5:
		print("    - increment_stat() no incrementa correctamente")
		success = false
	
	# Test set_stat
	PlayerDataManager.set_stat("test_stat_set", true)
	var set_result = PlayerDataManager.get_stat("test_stat_set", false)
	if set_result != true:
		print("    - set_stat() no establece correctamente")
		success = false
	
	# Test get_pause_pattern
	var pause = PlayerDataManager.get_pause_pattern()
	if not pause is float:
		print("    - get_pause_pattern() no retorna float")
		success = false
	
	return success

func _test_achievement_manager() -> bool:
	var success = true
	
	# Verificar que existe la lista de achievements
	var all_achievements = AchievementManager.get_all_achievements()
	if all_achievements.is_empty():
		print("    - No hay achievements definidos")
		success = false
	
	# Verificar que podemos obtener progress
	var progress = AchievementManager.get_achievement_progress("first_steps")
	if not progress is float:
		print("    - get_achievement_progress() no retorna float")
		success = false
	
	return success

func _test_protocol47() -> bool:
	var success = true
	
	# Verificar threat level
	var threat = Protocol47.get_threat_percentage()
	if not threat is int:
		print("    - get_threat_percentage() no retorna int")
		success = false
	
	# Verificar statistics
	var stats = Protocol47.get_statistics()
	if not stats.has("entities_deleted"):
		print("    - get_statistics() no contiene entities_deleted")
		success = false
	
	# Verificar logs
	var logs = Protocol47.get_logs(5)
	if not logs is Array:
		print("    - get_logs() no retorna Array")
		success = false
	
	return success

func _test_river_generator() -> bool:
	var success = true
	
	# Generar una sección
	var section = RiverGenerator.generate_river_section(0)
	
	if not section.has("biome"):
		print("    - generate_river_section() no contiene biome")
		success = false
	
	if not section.has("bridge"):
		print("    - generate_river_section() no contiene bridge")
		success = false
	
	if not section.has("blue_houses"):
		print("    - generate_river_section() no contiene blue_houses")
		success = false
	
	# Verificar bioma
	var biome = RiverGenerator.get_biome_at_km(0)
	if not biome.has("name"):
		print("    - get_biome_at_km() no contiene name")
		success = false
	
	return success

func _test_audio_manager() -> bool:
	var success = true
	
	# Verificar funciones existen
	if not AudioManager.has_method("play_sfx"):
		print("    - play_sfx() no existe")
		success = false
	
	if not AudioManager.has_method("play_ui_sound"):
		print("    - play_ui_sound() no existe")
		success = false
	
	if not AudioManager.has_method("play_ambient"):
		print("    - play_ambient() no existe")
		success = false
	
	if not AudioManager.has_method("stop_ambient"):
		print("    - stop_ambient() no existe")
		success = false
	
	# Verificar que get_current_music_track retorna string
	var track = AudioManager.get_current_music_track()
	if not track is String:
		print("    - get_current_music_track() no retorna String")
		success = false
	
	return success

func _test_export_manager() -> bool:
	var success = true
	
	# Verificar funciones existen
	if not ExportManager.has_method("is_house_exported"):
		print("    - is_house_exported() no existe")
		success = false
	
	if not ExportManager.has_method("get_export_count"):
		print("    - get_export_count() no existe")
		success = false
	
	# Verificar que get_export_count retorna int
	var count = ExportManager.get_export_count()
	if not count is int:
		print("    - get_export_count() no retorna int")
		success = false
	
	return success

func _test_letter_system() -> bool:
	var success = true

	var letter_system = LetterSystem.new()
	add_child(letter_system)

	# Generar una carta a partir de una acción genérica
	var letter = letter_system.register_action({
		"type": "generic",
		"kilometer": 5,
		"timestamp": Time.get_unix_time_from_system()
	})

	if not letter is Dictionary or letter.is_empty():
		print("    - register_action() no retorna una carta")
		success = false
	else:
		if letter.get("content", "").is_empty():
			print("    - La carta generada no tiene contenido")
			success = false
		if "{" in letter.get("content", "") and "}" in letter.get("content", ""):
			# Los placeholders {km}, {hour}... deben quedar todos sustituidos
			print("    - La carta contiene placeholders sin reemplazar: %s" % letter["content"])
			success = false
		if letter_system.get_letter_count() != 1:
			print("    - El cache volátil no contiene la carta")
			success = false

	# La carta de bienvenida debe crearse y emitirse
	var welcome = letter_system.create_welcome_letter()
	if welcome.get("content", "").is_empty():
		print("    - create_welcome_letter() sin contenido")
		success = false

	letter_system.queue_free()
	return success

func _test_special_events() -> bool:
	var success = true

	var events_system = SpecialEvents.new()
	add_child(events_system)

	# 47 es primo: debe detectarse
	if not events_system.is_prime_km(47):
		print("    - is_prime_km(47) debería ser true")
		success = false
	if events_system.is_prime_km(48):
		print("    - is_prime_km(48) debería ser false")
		success = false
	if not events_system.is_fibonacci_km(13):
		print("    - is_fibonacci_km(13) debería ser true")
		success = false
	if not events_system.is_power_of_two_km(64):
		print("    - is_power_of_two_km(64) debería ser true")
		success = false
	if not events_system.is_perfect_square(49):
		print("    - is_perfect_square(49) debería ser true")
		success = false

	# check_for_special_events debe detectar el primo y no repetirse
	var events = events_system.check_for_special_events(47)
	var found_prime = false
	for event in events:
		if event["type"] == "prime_kilometer":
			found_prime = true
	if not found_prime:
		print("    - check_for_special_events(47) no detectó el primo")
		success = false

	var repeat = events_system.check_for_special_events(47)
	if not repeat.is_empty():
		print("    - check_for_special_events(47) repitió eventos ya procesados")
		success = false

	# La búsqueda del próximo km especial no debe disparar eventos
	var before = events_system.get_all_triggered_events().size()
	events_system.get_next_special_km(50, 20)
	if events_system.get_all_triggered_events().size() != before:
		print("    - get_next_special_km() disparó eventos como efecto secundario")
		success = false

	events_system.queue_free()
	return success

func _test_theme() -> bool:
	var success = true
	
	# Verificar que UITheme existe (es autoload)
	if not UITheme:
		print("    - UITheme autoload no existe")
		return false
	
	# Verificar get_color
	var color = UITheme.get_color("primary_blue")
	if not color is Color:
		print("    - get_color() no retorna Color")
		success = false
	
	# Verificar high contrast toggle
	var initial = UITheme.is_high_contrast()
	UITheme.set_high_contrast(true)
	if not UITheme.is_high_contrast():
		print("    - set_high_contrast(true) no funciona")
		success = false
	UITheme.set_high_contrast(false)
	if UITheme.is_high_contrast():
		print("    - set_high_contrast(false) no funciona")
		success = false
	
	# Restaurar valor inicial
	UITheme.set_high_contrast(initial)
	
	return success
