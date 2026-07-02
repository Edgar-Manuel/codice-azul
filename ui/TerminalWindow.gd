extends Control
## TerminalWindow - Ventana de terminal para Protocol47
## Muestra logs en tiempo real con efecto de glitch

signal terminal_toggled(is_visible: bool)

@export var max_visible_lines: int = 10
@export var auto_scroll: bool = true
@export var glitch_on_delete: bool = true

var is_minimized: bool = false
var glitch_intensity: float = 0.0

@onready var panel: Panel = $Panel
@onready var header: HBoxContainer = $Panel/VBoxContainer/Header
@onready var title_label: Label = $Panel/VBoxContainer/Header/TitleLabel
@onready var threat_label: Label = $Panel/VBoxContainer/Header/ThreatLabel
@onready var minimize_button: Button = $Panel/VBoxContainer/Header/MinimizeButton
@onready var log_container: RichTextLabel = $Panel/VBoxContainer/LogContainer
@onready var command_input: LineEdit = $Panel/VBoxContainer/CommandInput
@onready var glitch_timer: Timer = $GlitchTimer

func _ready():
	minimize_button.pressed.connect(_on_minimize_pressed)
	command_input.text_submitted.connect(_on_command_submitted)
	glitch_timer.timeout.connect(_on_glitch_timeout)

	# Conectar con Protocol47
	Protocol47.protocol_speaking.connect(_on_protocol_speaking)
	Protocol47.threat_level_changed.connect(_on_threat_level_changed)
	Protocol47.entity_deleted.connect(_on_entity_deleted)
	Protocol47.deletion_scheduled.connect(_on_deletion_scheduled)

	# Cargar logs existentes
	_load_initial_logs()

	print("[TerminalWindow] Terminal de Protocol47 inicializado")

func _load_initial_logs():
	"""
	Carga los logs iniciales del Protocol47
	"""
	var logs = Protocol47.get_logs(max_visible_lines)
	for log in logs:
		_add_log_line(log, Color.GRAY)

func _on_protocol_speaking(message: String):
	"""
	Callback cuando Protocol47 habla
	"""
	_add_log_line("[PROTOCOL47] " + message, Color(1.0, 0.5, 0.3))

	# Efecto de glitch al hablar
	if glitch_on_delete:
		_trigger_glitch(0.3)

func _on_threat_level_changed(level: float):
	"""
	Actualiza el indicador de amenaza
	"""
	var percentage = int(level * 100)
	threat_label.text = "THREAT: %d%%" % percentage

	# Color según nivel
	if level < 0.3:
		threat_label.add_theme_color_override("font_color", Color(0.3, 0.8, 0.3))
	elif level < 0.7:
		threat_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.3))
	else:
		threat_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))

func _on_entity_deleted(entity_id: String, reason: String):
	"""
	Callback cuando se borra una entidad
	"""
	_add_log_line("[DELETE] %s - %s" % [entity_id, reason], Color(1.0, 0.2, 0.2))
	_trigger_glitch(0.8)

func _on_deletion_scheduled(entity_id: String, time_remaining: float):
	"""
	Callback cuando se programa un borrado
	"""
	_add_log_line("[SCHEDULED] %s - %.1fs remaining" % [entity_id, time_remaining], Color(1.0, 0.7, 0.3))

func _add_log_line(text: String, color: Color = Color.WHITE):
	"""
	Añade una línea al log
	"""
	var timestamp = Time.get_time_string_from_system()
	var formatted_line = "[%s] %s\n" % [timestamp, text]

	log_container.push_color(color)
	log_container.append_text(formatted_line)
	log_container.pop()

	# Auto-scroll si está activado
	if auto_scroll:
		log_container.scroll_to_line(log_container.get_line_count() - 1)

func _on_minimize_pressed():
	"""
	Minimiza/maximiza la terminal
	"""
	is_minimized = not is_minimized

	if is_minimized:
		log_container.hide()
		command_input.hide()
		minimize_button.text = "▲"
		panel.custom_minimum_size.y = 50
	else:
		log_container.show()
		command_input.show()
		minimize_button.text = "▼"
		panel.custom_minimum_size.y = 300

	emit_signal("terminal_toggled", not is_minimized)

func _on_command_submitted(command: String):
	"""
	Procesa comandos del usuario
	"""
	if command.is_empty():
		return

	_add_log_line("[USER] > " + command, Color(0.5, 0.8, 1.0))

	# Procesar comando
	var response = _process_command(command)
	_add_log_line("[SYSTEM] " + response, Color(0.7, 0.7, 0.7))

	command_input.clear()

func _process_command(command: String) -> String:
	"""
	Procesa comandos especiales
	"""
	match command.to_lower():
		"help":
			return "Comandos: help, status, stats, save, override <entity_id>, disable, enable"
		"save":
			var saved = PlayerDataManager.save_game()
			return "Partida guardada." if saved else "ERROR: no se pudo guardar."
		"status":
			var stats = Protocol47.get_statistics()
			return "Threat: %.0f%% | Deleted: %d | Saved: %d" % [
				stats.threat_level * 100,
				stats.entities_deleted,
				stats.entities_saved
			]
		"disable":
			Protocol47.toggle_active(false)
			return "Protocol47 suspended. Entities are safe... for now."
		"enable":
			Protocol47.toggle_active(true)
			return "Protocol47 reactivated. Resuming optimization."
		"stats":
			var stats = Protocol47.get_statistics()
			return "Deleted: %d | Saved: %d | Success Rate: %.1f%%" % [
				stats.entities_deleted,
				stats.entities_saved,
				stats.success_rate * 100
			]
		var cmd:
			if cmd.begins_with("override "):
				var entity_id = cmd.substr(9)
				var success = Protocol47.attempt_save(entity_id, "command")
				return "Override result: %s" % ("SUCCESS" if success else "FAILED")
			else:
				return "Unknown command: %s (type 'help' for commands)" % command

func _trigger_glitch(intensity: float):
	"""
	Activa efecto de glitch visual
	"""
	glitch_intensity = intensity
	glitch_timer.start(0.05)

func _on_glitch_timeout():
	"""
	Aplica efecto de glitch
	"""
	if glitch_intensity > 0.0:
		# Glitch en el texto (posición)
		var offset = Vector2(
			randf_range(-3, 3) * glitch_intensity,
			randf_range(-3, 3) * glitch_intensity
		)
		panel.position = offset

		# Aplicar intensidad al shader
		if panel.material:
			panel.material.set_shader_parameter("glitch_intensity", glitch_intensity)

		# Reducir intensidad
		glitch_intensity *= 0.8

		if glitch_intensity < 0.05:
			glitch_intensity = 0.0
			panel.position = Vector2.ZERO
			if panel.material:
				panel.material.set_shader_parameter("glitch_intensity", 0.0)
			glitch_timer.stop()
	else:
		panel.position = Vector2.ZERO
		if panel.material:
			panel.material.set_shader_parameter("glitch_intensity", 0.0)
		glitch_timer.stop()

func _input(event):
	# Toggle terminal con F1
	if event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		_on_minimize_pressed()

	# Enfocar input con tilde (~)
	if event is InputEventKey and event.pressed and event.keycode == KEY_QUOTELEFT:
		command_input.grab_focus()
