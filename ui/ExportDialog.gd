extends Control
## ExportDialog - Diálogo para exportar casas azules

signal export_confirmed(house: Node3D)
signal export_cancelled

var current_house: Node3D = null
var loading_timer: Timer = null
var loading_dots: int = 0

@onready var background: ColorRect = $Background
@onready var dialog_panel: PanelContainer = $DialogPanel
@onready var house_info_label: Label = $DialogPanel/VBoxContainer/HouseInfo
@onready var cancel_button: Button = $DialogPanel/VBoxContainer/ButtonsContainer/CancelButton
@onready var confirm_button: Button = $DialogPanel/VBoxContainer/ButtonsContainer/ConfirmButton
@onready var status_label: Label = $DialogPanel/VBoxContainer/StatusLabel

func _ready():
	hide()

	# Conectar botones
	cancel_button.pressed.connect(_on_cancel_pressed)
	confirm_button.pressed.connect(_on_confirm_pressed)
	background.gui_input.connect(_on_background_input)

	# Conectar señales de ExportManager
	ExportManager.export_completed.connect(_on_export_completed)
	ExportManager.export_failed.connect(_on_export_failed)

func show_for_house(house: Node3D):
	"""
	Muestra el diálogo para una casa específica
	"""
	current_house = house

	if not house:
		return

	# Actualizar información de la casa
	# ("prop" in node, no node.has(): los nodos no tienen has() y crasheaba)
	var house_id = house.house_id if "house_id" in house else "UNKNOWN"
	var kilometer = house.kilometer if "kilometer" in house else 0
	var discovery_time = house.discovery_time if "discovery_time" in house else 0
	var time_string = _format_timestamp(discovery_time)

	house_info_label.text = "Casa: %s | Km: %d | Descubierta: %s" % [
		house_id.left(8),
		kilometer,
		time_string
	]

	# Resetear estado
	status_label.text = ""
	confirm_button.disabled = false
	cancel_button.disabled = false

	# Verificar si ya fue exportada
	if ExportManager.is_house_exported(house_id):
		status_label.text = "⚠ Esta casa ya fue impresa anteriormente"
		status_label.add_theme_color_override("font_color", Color(1, 0.7, 0.3))

	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Fade in animation
	modulate = Color(1, 1, 1, 0)
	dialog_panel.scale = Vector2(0.9, 0.9)

	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.2).set_ease(Tween.EASE_OUT)
	tween.tween_property(dialog_panel, "scale", Vector2(1.0, 1.0), 0.2).set_ease(Tween.EASE_OUT)

func _format_timestamp(timestamp: int) -> String:
	"""
	Formatea timestamp a string legible
	"""
	var time_dict = Time.get_datetime_dict_from_unix_time(timestamp)
	return "%02d/%02d/%04d %02d:%02d" % [
		time_dict.day,
		time_dict.month,
		time_dict.year,
		time_dict.hour,
		time_dict.minute
	]

func _on_confirm_pressed():
	"""
	Usuario confirmó la exportación
	"""
	if not current_house:
		return

	# Deshabilitar botones durante exportación
	confirm_button.disabled = true
	cancel_button.disabled = true

	# Visual feedback para disabled state
	confirm_button.modulate = Color(0.5, 0.5, 0.5)
	cancel_button.modulate = Color(0.5, 0.5, 0.5)

	# Mostrar indicador de loading
	status_label.text = "Imprimiendo casa"
	status_label.add_theme_color_override("font_color", Color(0.5, 0.7, 1))
	_start_loading_animation()

	# Reproducir sonido
	AudioManager.play_ui_sound("button_click")

	# Iniciar exportación
	var result = ExportManager.export_house_to_file(current_house)

	if result.get("success", false):
		# La señal export_completed se encargará del resto
		pass
	else:
		# Error inmediato
		_on_export_failed(current_house.house_id, result.get("error", "Error desconocido"))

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
	Usuario canceló la exportación
	"""
	AudioManager.play_ui_sound("button_click")
	emit_signal("export_cancelled")
	await hide_dialog()

func _on_background_input(event: InputEvent):
	"""
	Click fuera del diálogo para cancelar
	"""
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_cancel_pressed()

func _on_export_completed(house_id: String, file_path: String):
	"""
	Callback cuando la exportación termina exitosamente
	"""
	if not current_house or current_house.house_id != house_id:
		return

	# Detener loading animation
	_stop_loading_animation()

	# Restaurar visual de botones
	confirm_button.modulate = Color(1, 1, 1)
	cancel_button.modulate = Color(1, 1, 1)

	status_label.text = "✓ Casa impresa exitosamente!"
	status_label.add_theme_color_override("font_color", Color(0.5, 1, 0.5))

	# Reproducir sonido de éxito
	AudioManager.play_ui_sound("button_click", 0.0, 3.0)

	# Mostrar ruta del archivo
	print("[ExportDialog] Archivo guardado en: %s" % file_path)

	# Emitir señal
	emit_signal("export_confirmed", current_house)

	# Cerrar después de 2 segundos
	await get_tree().create_timer(2.0).timeout
	await hide_dialog()

func _on_export_failed(house_id: String, error: String):
	"""
	Callback cuando la exportación falla
	"""
	status_label.text = "✗ Error: %s" % error
	status_label.add_theme_color_override("font_color", Color(1, 0.3, 0.3))

	# Reactivar botones
	confirm_button.disabled = false
	cancel_button.disabled = false

	# Reproducir sonido de error
	AudioManager.play_sfx("glitch", 0.2)

	# Detener loading animation
	_stop_loading_animation()

	# Restaurar visual de botones
	confirm_button.modulate = Color(1, 1, 1)
	cancel_button.modulate = Color(1, 1, 1)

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
	status_label.text = "Imprimiendo casa" + dots_text

func _input(event):
	"""
	Cerrar con ESC
	"""
	if visible and event.is_action_pressed("ui_cancel"):
		_on_cancel_pressed()
