extends Control
## PrivacyConsentDialog - Pantalla de consentimiento para exportación

signal consent_accepted
signal consent_declined

var consent_given: bool = false

@onready var background: ColorRect = $Background
@onready var consent_checkbox: CheckBox = $DialogPanel/VBoxContainer/CheckboxContainer/ConsentCheckbox
@onready var accept_button: Button = $DialogPanel/VBoxContainer/ButtonsContainer/AcceptButton
@onready var decline_button: Button = $DialogPanel/VBoxContainer/ButtonsContainer/DeclineButton

func _ready():
	hide()

	# Conectar señales
	consent_checkbox.toggled.connect(_on_checkbox_toggled)
	accept_button.pressed.connect(_on_accept_pressed)
	decline_button.pressed.connect(_on_decline_pressed)
	background.gui_input.connect(_on_background_input)

	# Cargar estado de consentimiento
	_load_consent_state()

func show_dialog():
	"""
	Muestra el diálogo de consentimiento
	"""
	if consent_given:
		# Ya dio consentimiento, no mostrar de nuevo
		emit_signal("consent_accepted")
		return

	consent_checkbox.button_pressed = false
	accept_button.disabled = true

	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_checkbox_toggled(button_pressed: bool):
	"""
	Habilita/deshabilita el botón de aceptar
	"""
	accept_button.disabled = not button_pressed
	if button_pressed:
		AudioManager.play_ui_sound("button_click")

func _on_accept_pressed():
	"""
	Usuario acepta el consentimiento
	"""
	consent_given = true
	_save_consent_state()

	print("[PrivacyConsent] Consentimiento aceptado")
	AudioManager.play_ui_sound("button_click", 0.0, 3.0)

	emit_signal("consent_accepted")
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_decline_pressed():
	"""
	Usuario rechaza el consentimiento
	"""
	print("[PrivacyConsent] Consentimiento rechazado")
	AudioManager.play_ui_sound("button_click")

	emit_signal("consent_declined")
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_background_input(event: InputEvent):
	"""
	Click fuera del diálogo - cuenta como rechazo
	"""
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_decline_pressed()

func _save_consent_state():
	"""
	Guarda el estado de consentimiento
	"""
	PlayerDataManager.save_data["privacy_consent_given"] = consent_given
	PlayerDataManager.save_data["privacy_consent_timestamp"] = Time.get_unix_time_from_system()
	PlayerDataManager.save_game()

func _load_consent_state():
	"""
	Carga el estado de consentimiento
	"""
	if PlayerDataManager.save_data.has("privacy_consent_given"):
		consent_given = PlayerDataManager.save_data["privacy_consent_given"]
		print("[PrivacyConsent] Consentimiento cargado: %s" % consent_given)

func has_consent() -> bool:
	"""
	Retorna si el usuario ha dado consentimiento
	"""
	return consent_given

func revoke_consent():
	"""
	Revoca el consentimiento (para testing o si el usuario cambia de opinión)
	"""
	consent_given = false
	_save_consent_state()
	print("[PrivacyConsent] Consentimiento revocado")

func _input(event):
	"""
	Cerrar con ESC - cuenta como rechazo
	"""
	if visible and event.is_action_pressed("ui_cancel"):
		_on_decline_pressed()
