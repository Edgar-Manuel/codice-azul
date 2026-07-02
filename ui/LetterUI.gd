extends Control
## LetterUI - Interfaz para mostrar cartas generadas
## Aparece con animación de máquina de escribir

signal letter_closed(letter_id: String)
signal letter_printed(letter_id: String)

@export var typing_speed: float = 0.05  # Segundos por carácter
@export var fade_in_duration: float = 0.3

var current_letter: Dictionary = {}
var letter_queue: Array = []
var is_showing: bool = false
var typing_timer: float = 0.0
var current_char_index: int = 0

@onready var panel: Panel = $Panel
@onready var letter_content: RichTextLabel = $Panel/MarginContainer/VBoxContainer/LetterContent
@onready var sender_label: Label = $Panel/MarginContainer/VBoxContainer/Header/SenderLabel
@onready var recipient_label: Label = $Panel/MarginContainer/VBoxContainer/Header/RecipientLabel
@onready var timestamp_label: Label = $Panel/MarginContainer/VBoxContainer/Footer/TimestampLabel
@onready var close_button: Button = $Panel/MarginContainer/VBoxContainer/Footer/CloseButton
@onready var print_button: Button = $Panel/MarginContainer/VBoxContainer/Footer/PrintButton
@onready var typing_sound: AudioStreamPlayer = $TypingSound

func _ready():
	hide()
	close_button.pressed.connect(_on_close_pressed)
	print_button.pressed.connect(_on_print_pressed)

	# Fallback: conectar con el LetterSystem si ya existe. En el flujo normal
	# no existe todavía (Main lo crea en su _ready, que corre DESPUÉS de este),
	# así que Main llama a bind_letter_system() explícitamente.
	var letter_system = get_node_or_null("/root/Main/LetterSystem")
	if letter_system:
		bind_letter_system(letter_system)

	print("[LetterUI] Sistema de UI de cartas inicializado")

func bind_letter_system(letter_system: Node):
	"""
	Vincula el LetterSystem a esta UI. Sin esta llamada las cartas se
	generaban pero nunca se mostraban al jugador.
	"""
	if letter_system and not letter_system.letter_created.is_connected(_on_letter_created):
		letter_system.letter_created.connect(_on_letter_created)

func _process(delta):
	if is_showing and current_char_index < current_letter.get("content", "").length():
		typing_timer += delta

		if typing_timer >= typing_speed:
			typing_timer = 0.0
			current_char_index += 1
			_update_visible_text()

			# Sonido de tecleo (cada 3 caracteres para no saturar)
			if current_char_index % 3 == 0:
				AudioManager.play_ui_sound("typing")

func _on_letter_created(letter: Dictionary):
	"""
	Callback cuando se crea una nueva carta
	"""
	letter_queue.append(letter)

	if not is_showing:
		_show_next_letter()

func _show_next_letter():
	"""
	Muestra la siguiente carta en la cola
	"""
	if letter_queue.is_empty():
		return

	current_letter = letter_queue.pop_front()
	is_showing = true
	current_char_index = 0
	typing_timer = 0.0

	# Configurar datos de la carta
	sender_label.text = "De: %s" % current_letter.get("sender", "Anónimo")
	recipient_label.text = "Para: %s" % current_letter.get("inferred_recipient", "Desconocido")

	var timestamp = current_letter.get("timestamp", 0)
	var datetime = Time.get_datetime_dict_from_unix_time(timestamp)
	timestamp_label.text = "%02d/%02d/%04d %02d:%02d" % [
		datetime.day,
		datetime.month,
		datetime.year,
		datetime.hour,
		datetime.minute
	]

	letter_content.text = ""

	# Animación de aparición
	modulate.a = 0.0
	show()

	# Sonido de abrir carta
	AudioManager.play_ui_sound("letter_open")

	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, fade_in_duration)

	print("[LetterUI] Mostrando carta: %s" % current_letter.get("id", "unknown"))

func _update_visible_text():
	"""
	Actualiza el texto visible con efecto de escritura
	"""
	var full_text = current_letter.get("content", "")
	var visible_text = full_text.substr(0, current_char_index)
	letter_content.text = visible_text

func _on_close_pressed():
	"""
	Cierra la carta actual
	"""
	_close_letter()

func _on_print_pressed():
	"""
	Imprime la carta (marca como preservada)
	"""
	print("[LetterUI] Imprimiendo carta: %s" % current_letter.get("id", "unknown"))
	emit_signal("letter_printed", current_letter.get("id", ""))

	# TODO: Generar PDF real
	_show_print_notification()

	_close_letter()

var _is_closing: bool = false

func _close_letter():
	"""
	Cierra la carta con animación
	"""
	# Evitar cierres duplicados (ESC + botón podían disparar dos
	# animaciones y emitir letter_closed dos veces)
	if _is_closing:
		return
	_is_closing = true

	# Sonido de cerrar carta
	AudioManager.play_ui_sound("letter_close")

	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, fade_in_duration)
	tween.finished.connect(_on_close_finished)

func _on_close_finished():
	"""
	Callback cuando termina la animación de cierre
	"""
	hide()
	is_showing = false
	_is_closing = false

	emit_signal("letter_closed", current_letter.get("id", ""))

	# Mostrar siguiente carta si hay
	if not letter_queue.is_empty():
		await get_tree().create_timer(0.5).timeout
		_show_next_letter()

func _show_print_notification():
	"""
	Muestra notificación de que la carta fue impresa
	"""
	# TODO: Crear notificación visual
	print("[LetterUI] Carta guardada en: user://PrintedLetters/")

func force_show_letter(letter: Dictionary):
	"""
	Fuerza mostrar una carta específica (para debug)
	"""
	letter_queue.push_front(letter)
	if not is_showing:
		_show_next_letter()

func get_queue_size() -> int:
	"""
	Retorna cantidad de cartas en cola
	"""
	return letter_queue.size()

func _input(event):
	# Cerrar con ESC
	if event.is_action_pressed("ui_cancel") and is_showing:
		_close_letter()

	# Saltar animación con Space
	if event.is_action_pressed("ui_accept") and is_showing:
		current_char_index = current_letter.get("content", "").length()
		_update_visible_text()
