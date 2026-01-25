extends Control
## ConfirmDialog - Diálogo de confirmación reutilizable para acciones destructivas

signal confirmed
signal cancelled

@onready var panel: PanelContainer = $Panel
@onready var title_label: Label = $Panel/VBoxContainer/TitleLabel
@onready var message_label: RichTextLabel = $Panel/VBoxContainer/MessageLabel
@onready var confirm_button: Button = $Panel/VBoxContainer/ButtonsContainer/ConfirmButton
@onready var cancel_button: Button = $Panel/VBoxContainer/ButtonsContainer/CancelButton

var tween: Tween

func _ready():
	hide()

	# Conectar botones
	confirm_button.pressed.connect(_on_confirm_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)

	# Inicialmente oculto
	modulate = Color(1, 1, 1, 0)

func show_dialog(title: String, message: String, confirm_text: String = "Confirmar", cancel_text: String = "Cancelar"):
	"""
	Muestra el diálogo de confirmación
	"""
	title_label.text = title
	message_label.text = "[center]" + message + "[/center]"
	confirm_button.text = confirm_text
	cancel_button.text = cancel_text

	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Fade in animation
	if tween:
		tween.kill()

	tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.2).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.2).set_ease(Tween.EASE_OUT).from(Vector2(0.9, 0.9))

	await tween.finished

	# Focus en botón de cancelar (safer default)
	cancel_button.grab_focus()

func hide_dialog():
	"""
	Oculta el diálogo con animación
	"""
	if tween:
		tween.kill()

	tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.15).set_ease(Tween.EASE_IN)
	tween.tween_property(panel, "scale", Vector2(0.9, 0.9), 0.15).set_ease(Tween.EASE_IN)

	await tween.finished
	hide()

func _on_confirm_pressed():
	"""
	Usuario confirmó la acción
	"""
	AudioManager.play_ui_sound("button_click")
	await hide_dialog()
	emit_signal("confirmed")

func _on_cancel_pressed():
	"""
	Usuario canceló la acción
	"""
	AudioManager.play_ui_sound("button_click")
	await hide_dialog()
	emit_signal("cancelled")

func _input(event):
	"""
	Manejo de input - ESC cancela
	"""
	if visible and event.is_action_pressed("ui_cancel"):
		_on_cancel_pressed()
		get_viewport().set_input_as_handled()
