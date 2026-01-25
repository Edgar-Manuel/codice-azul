extends Node
## ExportManager - Sistema de Exportación de Casas Azules
## Permite "imprimir" casas como archivos exportables con códigos QR

signal export_started(house_id: String)
signal export_completed(house_id: String, file_path: String)
signal export_failed(house_id: String, error: String)
signal import_started(qr_data: String)
signal import_completed(house_id: String)
signal import_failed(error: String)

# Directorio de exportación
const EXPORT_DIR = "user://exported_houses/"
const MAX_EXPORT_SIZE_KB = 50  # Límite de tamaño por export

# Casas exportadas (golden houses)
var exported_houses: Dictionary = {}  # {house_id: {data, timestamp, qr_code}}

func _ready():
	print("[ExportManager] Sistema de exportación inicializado")

	# Crear directorio si no existe
	var dir = DirAccess.open("user://")
	if dir and not dir.dir_exists("exported_houses"):
		dir.make_dir("exported_houses")

	_load_exported_houses()

func export_house_to_file(house: Node3D) -> Dictionary:
	"""
	Exporta una casa azul a un archivo de texto formateado
	Retorna: {success: bool, file_path: String, qr_data: String}
	"""
	if not house:
		return {"success": false, "error": "Casa inválida"}

	var house_id = house.house_id if house.has("house_id") else "unknown"

	emit_signal("export_started", house_id)

	# Recopilar datos de la casa
	var house_data = _collect_house_data(house)

	# Generar código QR (string codificado)
	var qr_data = _generate_qr_data(house_data)

	# Validar tamaño
	if qr_data.length() > MAX_EXPORT_SIZE_KB * 1024:
		var error_msg = "Datos exceden límite de %d KB\n\n→ Esta casa tiene datos muy complejos para exportar\n→ Esto es muy raro y puede indicar un bug\n→ Por favor reporta este problema" % MAX_EXPORT_SIZE_KB
		emit_signal("export_failed", house_id, error_msg)
		return {"success": false, "error": error_msg}

	# Generar archivo formateado
	var file_path = EXPORT_DIR + "casa_%s.txt" % house_id
	var content = _generate_export_document(house_data, qr_data)

	# Guardar archivo
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if file:
		file.store_string(content)
		file.close()

		# Registrar exportación
		exported_houses[house_id] = {
			"data": house_data,
			"timestamp": Time.get_unix_time_from_system(),
			"qr_code": qr_data,
			"file_path": file_path
		}

		_save_exported_houses()

		# Actualizar estadísticas
		PlayerDataManager.increment_stat("houses_printed", 1)

		# Marcar casa como dorada
		if house.has_method("set_golden_flag"):
			house.set_golden_flag(true)

		print("[ExportManager] Casa %s exportada a %s" % [house_id, file_path])
		emit_signal("export_completed", house_id, file_path)

		return {
			"success": true,
			"file_path": file_path,
			"qr_data": qr_data,
			"house_data": house_data
		}
	else:
		var error = "No se pudo crear archivo\n\n→ Verifica que tengas permisos de escritura\n→ Comprueba que haya espacio en disco\n→ El directorio user://exported_houses/ debe ser accesible"
		emit_signal("export_failed", house_id, error)
		return {"success": false, "error": error}

func _collect_house_data(house: Node3D) -> Dictionary:
	"""
	Recopila todos los datos relevantes de una casa
	"""
	var data = {
		"house_id": house.house_id if house.has("house_id") else "unknown",
		"kilometer": house.kilometer if house.has("kilometer") else 0,
		"position": {
			"x": house.position.x,
			"y": house.position.y,
			"z": house.position.z
		},
		"color": {
			"r": house.house_color.r if house.has("house_color") else 0.5,
			"g": house.house_color.g if house.has("house_color") else 0.5,
			"b": house.house_color.b if house.has("house_color") else 1.0
		},
		"is_golden": house.is_golden_flag if house.has("is_golden_flag") else false,
		"discovery_time": house.discovery_time if house.has("discovery_time") else Time.get_unix_time_from_system(),
		"player_seed": PlayerDataManager.player_seed.left(16),  # Hash parcial para verificación
		"export_timestamp": Time.get_unix_time_from_system(),
		"game_version": "0.5.0-alpha"
	}

	return data

func _generate_qr_data(house_data: Dictionary) -> String:
	"""
	Genera string codificado para QR (Base64 de JSON comprimido)
	"""
	var json_string = JSON.stringify(house_data)
	var bytes = json_string.to_utf8_buffer()
	var compressed = bytes.compress(FileAccess.COMPRESSION_GZIP)
	var base64 = Marshalls.raw_to_base64(compressed)

	return base64

func _generate_export_document(house_data: Dictionary, qr_data: String) -> String:
	"""
	Genera documento formateado tipo PDF en texto
	"""
	var time_dict = Time.get_datetime_dict_from_system()
	var date_string = "%04d-%02d-%02d %02d:%02d:%02d" % [
		time_dict.year, time_dict.month, time_dict.day,
		time_dict.hour, time_dict.minute, time_dict.second
	]

	var doc = """
╔══════════════════════════════════════════════════════════════╗
║                      CODICE AZUL                            ║
║                  CERTIFICADO DE CASA AZUL                   ║
╚══════════════════════════════════════════════════════════════╝

───────────────────────────────────────────────────────────────

DATOS DE LA CASA

  ID de Casa:     %s
  Kilómetro:      %d
  Posición:       (%.1f, %.1f, %.1f)
  Color RGB:      (%.2f, %.2f, %.2f)

  Fecha de Descubrimiento: [TIMESTAMP: %d]
  Fecha de Exportación:    %s
  Versión del Juego:       %s

───────────────────────────────────────────────────────────────

CÓDIGO QR DE IMPORTACIÓN

Para reimportar esta casa en CODICE AZUL, copia el siguiente
código y úsalo en el menú de Importación (opción "Escanear QR"):

┌────────────────────────────────────────────────────────────┐
│                                                            │
│  QR_CODE_DATA_START                                       │
│                                                            │
│  %s
│                                                            │
│  QR_CODE_DATA_END                                         │
│                                                            │
└────────────────────────────────────────────────────────────┘

───────────────────────────────────────────────────────────────

INSTRUCCIONES DE IMPORTACIÓN

1. Abre CODICE AZUL
2. Ve al menú principal → "Importar Casa"
3. Copia y pega el código QR mostrado arriba
4. Confirma la importación
5. La casa aparecerá como "Casa Dorada" en tu río

───────────────────────────────────────────────────────────────

NOTA SOBRE PRIVACIDAD

Este archivo NO contiene información personal identificable.
Solo contiene:
- Coordenadas procedurales de la casa
- Color generado proceduralmente
- Hash parcial del jugador (primeros 16 caracteres)

Es seguro compartir este archivo con otros jugadores.
Al importarlo, la casa aparecerá en su río como "memoria compartida".

───────────────────────────────────────────────────────────────

MENSAJE DEL PROTOCOLO

  "Una casa impresa es una casa que recuerda.
   El papel outlives el código.
   Comparte este archivo. Comparte la memoria."

   — Protocol47, momentáneamente desactivado

───────────────────────────────────────────────────────────────

Generado por CODICE AZUL v%s
Semilla del Jugador (parcial): %s
Archivo de Exportación ID: %s

╔══════════════════════════════════════════════════════════════╗
║  "No todo puede salvarse. Pero esto sí."                    ║
╚══════════════════════════════════════════════════════════════╝
""" % [
		house_data.get("house_id", "UNKNOWN"),
		house_data.get("kilometer", 0),
		house_data.get("position", {}).get("x", 0),
		house_data.get("position", {}).get("y", 0),
		house_data.get("position", {}).get("z", 0),
		house_data.get("color", {}).get("r", 0),
		house_data.get("color", {}).get("g", 0),
		house_data.get("color", {}).get("b", 0),
		house_data.get("discovery_time", 0),
		date_string,
		house_data.get("game_version", "UNKNOWN"),
		_format_qr_data_for_display(qr_data),
		house_data.get("game_version", "UNKNOWN"),
		house_data.get("player_seed", "UNKNOWN"),
		house_data.get("house_id", "UNKNOWN")
	]

	return doc

func _format_qr_data_for_display(qr_data: String) -> String:
	"""
	Formatea el código QR para display (líneas de 60 chars)
	"""
	var formatted = ""
	var line_length = 58  # 60 chars - 2 para bordes

	for i in range(0, qr_data.length(), line_length):
		var chunk = qr_data.substr(i, line_length)
		formatted += "│  " + chunk
		# Rellenar con espacios si es necesario
		while chunk.length() < line_length:
			formatted += " "
			chunk += " "
		formatted += "\n"

	return formatted.trim_suffix("\n")

func import_house_from_qr(qr_data: String) -> Dictionary:
	"""
	Importa una casa desde código QR
	Retorna: {success: bool, house_data: Dictionary}
	"""
	emit_signal("import_started", qr_data)

	# Limpiar QR data (remover espacios y saltos de línea)
	var clean_qr = qr_data.strip_edges().replace("\n", "").replace(" ", "").replace("\t", "")

	# Decodificar Base64
	var compressed = Marshalls.base64_to_raw(clean_qr)
	if compressed.is_empty():
		var error_msg = "Código QR inválido\n\n→ Asegúrate de copiar el código completo entre los markers\n→ Debe empezar con 'H4sI' (GZIP signature)\n→ Verifica que no haya caracteres extra o rotos"
		emit_signal("import_failed", error_msg)
		return {"success": false, "error": error_msg}

	# Descomprimir
	var decompressed = compressed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	if decompressed.is_empty():
		var error_msg = "Error al descomprimir datos\n\n→ El código QR puede estar incompleto o dañado\n→ Intenta copiar de nuevo desde el archivo .txt original\n→ Si el problema persiste, el archivo fuente puede estar corrupto"
		emit_signal("import_failed", error_msg)
		return {"success": false, "error": error_msg}

	# Parse JSON
	var json_string = decompressed.get_string_from_utf8()
	var json = JSON.new()
	var parse_result = json.parse(json_string)

	if parse_result != OK:
		var error_msg = "Formato de datos inválido\n\n→ Los datos no están en formato JSON válido\n→ Puede que el código QR se haya modificado manualmente\n→ Usa solo códigos QR generados por CODICE AZUL"
		emit_signal("import_failed", error_msg)
		return {"success": false, "error": error_msg}

	var house_data = json.data

	# Validar datos
	if not house_data.has("house_id") or not house_data.has("kilometer"):
		var error_msg = "Casa incompleta\n\n→ Faltan datos esenciales (house_id o kilometer)\n→ El código puede ser de una versión antigua del juego\n→ Pide al remitente que exporte la casa de nuevo"
		emit_signal("import_failed", error_msg)
		return {"success": false, "error": error_msg}

	# Registrar casa importada
	var house_id = house_data["house_id"]
	exported_houses[house_id] = {
		"data": house_data,
		"timestamp": Time.get_unix_time_from_system(),
		"qr_code": qr_data,
		"is_imported": true
	}

	_save_exported_houses()

	# Actualizar estadísticas
	PlayerDataManager.increment_stat("houses_imported", 1)

	print("[ExportManager] Casa %s importada desde QR" % house_id)
	emit_signal("import_completed", house_id)

	return {
		"success": true,
		"house_data": house_data
	}

func is_house_exported(house_id: String) -> bool:
	"""
	Verifica si una casa ya fue exportada (es golden)
	"""
	return exported_houses.has(house_id)

func get_exported_house_data(house_id: String) -> Dictionary:
	"""
	Retorna datos de una casa exportada
	"""
	return exported_houses.get(house_id, {})

func get_all_exported_houses() -> Array:
	"""
	Retorna lista de todas las casas exportadas
	"""
	return exported_houses.keys()

func get_export_count() -> int:
	"""
	Retorna cantidad de casas exportadas
	"""
	return exported_houses.size()

func _save_exported_houses():
	"""
	Guarda lista de casas exportadas en save file
	"""
	PlayerDataManager.save_data["exported_houses"] = exported_houses
	PlayerDataManager.save_game()

func _load_exported_houses():
	"""
	Carga lista de casas exportadas del save file
	"""
	if PlayerDataManager.save_data.has("exported_houses"):
		exported_houses = PlayerDataManager.save_data["exported_houses"]
		print("[ExportManager] Cargadas %d casas exportadas" % exported_houses.size())

func delete_exported_house(house_id: String) -> bool:
	"""
	Elimina una casa exportada (PELIGROSO - pide confirmación)
	"""
	if not exported_houses.has(house_id):
		return false

	# Eliminar archivo si existe
	var house_info = exported_houses[house_id]
	if house_info.has("file_path"):
		var dir = DirAccess.open("user://")
		if dir:
			dir.remove(house_info["file_path"])

	exported_houses.erase(house_id)
	_save_exported_houses()

	print("[ExportManager] Casa exportada %s eliminada" % house_id)
	return true

func get_export_stats() -> Dictionary:
	"""
	Retorna estadísticas de exportación
	"""
	var total = exported_houses.size()
	var imported = 0
	var exported = 0

	for house_info in exported_houses.values():
		if house_info.get("is_imported", false):
			imported += 1
		else:
			exported += 1

	return {
		"total": total,
		"exported_by_player": exported,
		"imported_from_others": imported
	}
