extends Control
## ImportDialog - Diálogo para importar casas desde códigos QR

signal import_completed(house_data: Dictionary)
signal import_cancelled

var loading_timer: Timer = null
var loading_dots: int = 0

@onready var background: ColorRect = $Background
@onready var dialog_panel: PanelContainer = $DialogPanel
@onready var qr_input_text: TextEdit = $DialogPanel/VBoxContainer/QRInputText
@onready var clear_button: Button = $DialogPanel/VBoxContainer/ButtonsContainer/ClearButton
@onready var cancel_button: Button = $DialogPanel/VBoxContainer/ButtonsContainer/CancelButton
@onready var import_button: Button = $DialogPanel/VBoxContainer/ButtonsContainer/ImportButton
@onready var status_label: Label = $DialogPanel/VBoxContainer/StatusLabel

func _ready():
	hide()

	# Conectar botones
	clear_button.pressed.connect(_on_clear_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)
	import_button.pressed.connect(_on_import_pressed)
	background.gui_input.connect(_on_background_input)

	# Conectar señales de ExportManager
	ExportManager.import_completed.connect(_on_import_manager_completed)
	ExportManager.import_failed.connect(_on_import_manager_failed)

func show_dialog():
	"""
	Muestra el diálogo de importación
	"""
	qr_input_text.text = ""
	status_label.text = ""
	import_button.disabled = false
	cancel_button.disabled = false

	# Restaurar modulate de botones
	import_button.modulate = Color(1, 1, 1)
	cancel_button.modulate = Color(1, 1, 1)

	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Fade in animation
	modulate = Color(1, 1, 1, 0)
	dialog_panel.scale = Vector2(0.9, 0.9)

	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.2).set_ease(Tween.EASE_OUT)
	tween.tween_property(dialog_panel, "scale", Vector2(1.0, 1.0), 0.2).set_ease(Tween.EASE_OUT)

	await tween.finished
	qr_input_text.grab_focus()

func _on_clear_pressed():
	"""
	Limpia el campo de texto
	"""
	qr_input_text.text = ""
	status_label.text = ""
	AudioManager.play_ui_sound("button_click")

func hide_dialog():
	"""
	Oculta el diálogo con animación
	"""
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.15).set_ease(Tween.EASE_IN)
	tween.tween_property(dialog_panel, "scale", Vector2(0.9, 0.9), 0.15).set_ease(Tween.EASE_IN)

	await tween.finished
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_cancel_pressed():
	"""
	Cancela la importación
	"""
	AudioManager.play_ui_sound("button_click")
	emit_signal("import_cancelled")
	await hide_dialog()

func _on_import_pressed():
	"""
	Inicia el proceso de importación
	"""
	var qr_text = qr_input_text.text.strip_edges()

	if qr_text.is_empty():
		status_label.text = "⚠ Por favor ingresa un código QR"
		status_label.add_theme_color_override("font_color", Color(1, 0.7, 0.3))
		AudioManager.play_sfx("glitch", 0.1)
		return

	# Deshabilitar botones durante importación
	import_button.disabled = true
	cancel_button.disabled = true

	# Visual feedback para disabled state
	import_button.modulate = Color(0.5, 0.5, 0.5)
	cancel_button.modulate = Color(0.5, 0.5, 0.5)

	# Mostrar indicador de loading
	status_label.text = "Importando casa"
	status_label.add_theme_color_override("font_color", Color(0.5, 0.7, 1))
	_start_loading_animation()

	# Reproducir sonido
	AudioManager.play_ui_sound("button_click")

	# Extraer código QR del texto (entre markers)
	var qr_data = _extract_qr_data(qr_text)

	if qr_data.is_empty():
		qr_data = qr_text  # Asumir que es solo el código

	# Iniciar importación
	var result = ExportManager.import_house_from_qr(qr_data)

	if not result.get("success", false):
		# Error inmediato
		_on_import_manager_failed(result.get("error", "Error desconocido"))

func _extract_qr_data(text: String) -> String:
	"""
	Extrae el código QR del texto completo (entre markers)
	"""
	var start_marker = "QR_CODE_DATA_START"
	var end_marker = "QR_CODE_DATA_END"

	var start_pos = text.find(start_marker)
	var end_pos = text.find(end_marker)

	if start_pos == -1 or end_pos == -1:
		return ""  # No se encontraron markers

	# Extraer texto entre markers
	var qr_start = start_pos + start_marker.length()
	var qr_data = text.substr(qr_start, end_pos - qr_start)

	# Limpiar (remover espacios, saltos de línea, etc.)
	qr_data = qr_data.strip_edges()
	qr_data = qr_data.replace("\n", "")
	qr_data = qr_data.replace(" ", "")
	qr_data = qr_data.replace("\t", "")
	qr_data = qr_data.replace("│", "")  # Remover bordes del formato de texto

	return qr_data

func _on_background_input(event: InputEvent):
	"""
	Click fuera del diálogo para cancelar
	"""
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_cancel_pressed()

func _on_import_manager_completed(house_id: String):
	"""
	Callback cuando la importación termina exitosamente
	"""
	# Detener loading animation
	_stop_loading_animation()

	# Restaurar visual de botones
	import_button.modulate = Color(1, 1, 1)
	cancel_button.modulate = Color(1, 1, 1)

	status_label.text = "✓ Casa importada exitosamente!"
	status_label.add_theme_color_override("font_color", Color(0.5, 1, 0.5))

	# Reproducir sonido de éxito
	AudioManager.play_ui_sound("button_click", 0.0, 3.0)

	# Obtener datos de la casa importada
	var house_data = ExportManager.get_exported_house_data(house_id)

	print("[ImportDialog] Casa %s importada" % house_id)

	# Emitir señal
	emit_signal("import_completed", house_data)

	# Cerrar después de 2 segundos
	await get_tree().create_timer(2.0).timeout
	await hide_dialog()

func _on_import_manager_failed(error: String):
	"""
	Callback cuando la importación falla
	"""
	# Detener loading animation
	_stop_loading_animation()

	status_label.text = "✗ Error: %s" % error
	status_label.add_theme_color_override("font_color", Color(1, 0.3, 0.3))

	# Reactivar botones
	import_button.disabled = false
	cancel_button.disabled = false

	# Restaurar visual de botones
	import_button.modulate = Color(1, 1, 1)
	cancel_button.modulate = Color(1, 1, 1)

	# Reproducir sonido de error
	AudioManager.play_sfx("glitch", 0.2)

func _start_loading_animation():
	"""
	Inicia la animación de loading con puntos
	"""
	loading_dots = 0

	if not loading_timer:
		loading_timer = Timer.new()
		loading_timer.wait_time = 0.5
		loading_timer.one_shot = false
		loading_timer.timeout.connect(_update_loading_dots)
		add_child(loading_timer)

	loading_timer.start()

func _stop_loading_animation():
	"""
	Detiene la animación de loading
	"""
	if loading_timer and loading_timer.is_inside_tree():
		loading_timer.stop()

func _update_loading_dots():
	"""
	Actualiza los puntos de la animación de loading
	"""
	loading_dots = (loading_dots + 1) % 4
	var dots_text = ".".repeat(loading_dots)
	status_label.text = "Importando casa" + dots_text

func _input(event):
	"""
	Cerrar con ESC
	"""
	if visible and event.is_action_pressed("ui_cancel"):
		_on_cancel_pressed()
