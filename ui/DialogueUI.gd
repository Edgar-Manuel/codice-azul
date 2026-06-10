extends Control
## DialogueUI - Subtítulos de diálogo de NPCs
## Antes los diálogos solo se imprimían en la consola: el jugador
## nunca veía el contenido narrativo del juego.
## Los NPCs lo invocan vía: get_tree().call_group("dialogue_ui", "show_dialogue", ...)

@export var typing_speed: float = 0.03  # Segundos por carácter
@export var hold_duration: float = 4.0  # Tiempo visible tras terminar de escribir

@onready var panel: PanelContainer = $Panel
@onready var speaker_label: Label = $Panel/MarginContainer/VBoxContainer/SpeakerLabel
@onready var dialogue_label: Label = $Panel/MarginContainer/VBoxContainer/DialogueLabel

var _full_text: String = ""
var _char_index: int = 0
var _typing_timer: float = 0.0
var _hold_timer: float = 0.0
var _state: int = STATE_HIDDEN

enum { STATE_HIDDEN, STATE_TYPING, STATE_HOLDING, STATE_FADING }

func _ready():
	add_to_group("dialogue_ui")
	panel.modulate.a = 0.0
	panel.hide()

func _process(delta):
	match _state:
		STATE_TYPING:
			_typing_timer += delta
			while _typing_timer >= typing_speed and _char_index < _full_text.length():
				_typing_timer -= typing_speed
				_char_index += 1
			dialogue_label.text = _full_text.substr(0, _char_index)
			if _char_index >= _full_text.length():
				_state = STATE_HOLDING
				_hold_timer = hold_duration
		STATE_HOLDING:
			_hold_timer -= delta
			if _hold_timer <= 0.0:
				_fade_out()

func show_dialogue(speaker: String, text: String):
	"""
	Muestra un diálogo con efecto de máquina de escribir.
	Si llega un diálogo nuevo mientras otro está visible, lo reemplaza.
	"""
	if text.strip_edges().is_empty():
		return

	speaker_label.text = speaker
	dialogue_label.text = ""
	_full_text = text
	_char_index = 0
	_typing_timer = 0.0
	_state = STATE_TYPING

	panel.show()
	var tween = create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.2)

func hide_dialogue():
	"""
	Oculta el diálogo inmediatamente (ej. cuando el jugador se aleja)
	"""
	if _state == STATE_HIDDEN:
		return
	_fade_out()

func _fade_out():
	_state = STATE_FADING
	var tween = create_tween()
	tween.tween_property(panel, "modulate:a", 0.0, 0.3)
	tween.finished.connect(func():
		if _state == STATE_FADING:
			panel.hide()
			_state = STATE_HIDDEN
	)

func _input(event):
	# Saltar la animación de escritura con la acción de interactuar
	if _state == STATE_TYPING and event.is_action_pressed("interact"):
		_char_index = _full_text.length()
		dialogue_label.text = _full_text
		_state = STATE_HOLDING
		_hold_timer = hold_duration
